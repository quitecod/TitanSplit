import "dotenv/config";
import cors from "cors";
import express from "express";
import { initSchema, pool } from "./db.js";

const app = express();
app.use(cors());
app.use(express.json({ limit: "2mb" }));

// Optional API key protection when API_KEY env var is set on Render
app.use("/api", (req, res, next) => {
  const expectedKey = process.env.API_KEY;
  if (!expectedKey) return next();
  if (req.header("x-api-key") !== expectedKey) {
    return res.status(401).json({ error: "Unauthorized" });
  }
  next();
});

app.get("/health", async (_req, res) => {
  try {
    await pool.query("SELECT 1");
    res.json({ status: "ok", db: "connected" });
  } catch (err) {
    res.status(500).json({ status: "error", message: err.message });
  }
});

// Returns full state matching Swift's PersistedState
app.get("/api/state", async (_req, res) => {
  try {
    const [sessionsRes, recordsRes, checklistRes] = await Promise.all([
      pool.query(`
        SELECT id, date, day_of_week, muscle_group, duration_minutes, session_notes, exercises
        FROM workout_sessions
        ORDER BY date DESC
      `),
      pool.query(`
        SELECT exercise_name, weight_kg, reps, date, estimated_1rm
        FROM personal_records
        ORDER BY weight_kg DESC
      `),
      pool.query(`SELECT value FROM app_state WHERE key = 'rest_day_checklist'`),
    ]);

    const sessions = sessionsRes.rows.map((r) => ({
      id: r.id,
      date: r.date,
      day: r.day_of_week,
      muscleGroup: r.muscle_group,
      durationMinutes: r.duration_minutes,
      sessionNotes: r.session_notes,
      exercises: r.exercises,
    }));

    const records = recordsRes.rows.map((r) => ({
      exerciseName: r.exercise_name,
      weightKg: r.weight_kg,
      reps: r.reps,
      date: r.date,
      estimated1RM: r.estimated_1rm,
    }));

    const restDayChecklist = checklistRes.rows[0]?.value ?? [];

    res.json({ sessions, records, restDayChecklist });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Save a completed workout session and upsert any new PRs
app.post("/api/sessions", async (req, res) => {
  const { session, records = [] } = req.body ?? {};
  if (!session || !session.id || !session.date || !session.day || !session.muscleGroup) {
    return res.status(400).json({ error: "Invalid session payload" });
  }

  const client = await pool.connect();
  try {
    await client.query("BEGIN");

    await client.query(
      `
      INSERT INTO workout_sessions (id, date, day_of_week, muscle_group, duration_minutes, session_notes, exercises)
      VALUES ($1, $2, $3, $4, $5, $6, $7)
      ON CONFLICT (id) DO UPDATE SET
        date = EXCLUDED.date,
        day_of_week = EXCLUDED.day_of_week,
        muscle_group = EXCLUDED.muscle_group,
        duration_minutes = EXCLUDED.duration_minutes,
        session_notes = EXCLUDED.session_notes,
        exercises = EXCLUDED.exercises
      `,
      [
        session.id,
        session.date,
        session.day,
        session.muscleGroup,
        session.durationMinutes ?? 45,
        session.sessionNotes ?? "",
        JSON.stringify(session.exercises ?? []),
      ]
    );

    for (const rec of records) {
      await client.query(
        `
        INSERT INTO personal_records (exercise_name, weight_kg, reps, date, estimated_1rm, updated_at)
        VALUES ($1, $2, $3, $4, $5, NOW())
        ON CONFLICT (exercise_name) DO UPDATE SET
          weight_kg = CASE
            WHEN EXCLUDED.weight_kg > personal_records.weight_kg
              OR (EXCLUDED.weight_kg = personal_records.weight_kg AND EXCLUDED.reps > personal_records.reps)
            THEN EXCLUDED.weight_kg
            ELSE personal_records.weight_kg
          END,
          reps = CASE
            WHEN EXCLUDED.weight_kg > personal_records.weight_kg
              OR (EXCLUDED.weight_kg = personal_records.weight_kg AND EXCLUDED.reps > personal_records.reps)
            THEN EXCLUDED.reps
            ELSE personal_records.reps
          END,
          date = CASE
            WHEN EXCLUDED.weight_kg > personal_records.weight_kg
              OR (EXCLUDED.weight_kg = personal_records.weight_kg AND EXCLUDED.reps > personal_records.reps)
            THEN EXCLUDED.date
            ELSE personal_records.date
          END,
          estimated_1rm = GREATEST(personal_records.estimated_1rm, EXCLUDED.estimated_1rm),
          updated_at = NOW()
        `,
        [rec.exerciseName, rec.weightKg, rec.reps, rec.date, rec.estimated1RM]
      );
    }

    await client.query("COMMIT");
    res.status(201).json({ ok: true, id: session.id });
  } catch (err) {
    await client.query("ROLLBACK");
    res.status(500).json({ error: err.message });
  } finally {
    client.release();
  }
});

// Clear all workout session history
app.delete("/api/sessions", async (_req, res) => {
  try {
    await pool.query("DELETE FROM workout_sessions");
    res.json({ ok: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Persist rest day checklist
app.put("/api/checklist", async (req, res) => {
  const { restDayChecklist } = req.body ?? {};
  if (!Array.isArray(restDayChecklist)) {
    return res.status(400).json({ error: "restDayChecklist must be an array" });
  }
  try {
    await pool.query(
      `
      INSERT INTO app_state (key, value, updated_at)
      VALUES ('rest_day_checklist', $1, NOW())
      ON CONFLICT (key) DO UPDATE SET
        value = EXCLUDED.value,
        updated_at = NOW()
      `,
      [JSON.stringify(restDayChecklist)]
    );
    res.json({ ok: true, restDayChecklist });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const port = process.env.PORT || 3000;

initSchema()
  .then(() => {
    app.listen(port, () => {
      console.log(`TitanSplit API listening on port ${port}`);
    });
  })
  .catch((err) => {
    console.error("Failed to initialize database schema:", err);
    process.exit(1);
  });
