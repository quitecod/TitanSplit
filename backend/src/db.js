import pg from "pg";

const { Pool } = pg;

const connectionString = process.env.DATABASE_URL;
if (!connectionString) {
  throw new Error("DATABASE_URL environment variable is required");
}

// Render external URLs (and production Postgres) require TLS
const useSSL =
  connectionString.includes("render.com") ||
  process.env.NODE_ENV === "production" ||
  process.env.PGSSLMODE === "require";

export const pool = new Pool({
  connectionString,
  ssl: useSSL ? { rejectUnauthorized: false } : false,
});

export async function initSchema() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS workout_sessions (
      id UUID PRIMARY KEY,
      date TIMESTAMPTZ NOT NULL,
      day_of_week INT NOT NULL,
      muscle_group TEXT NOT NULL,
      duration_minutes INT NOT NULL,
      session_notes TEXT NOT NULL DEFAULT '',
      exercises JSONB NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS personal_records (
      exercise_name TEXT PRIMARY KEY,
      weight_kg DOUBLE PRECISION NOT NULL,
      reps INT NOT NULL,
      date TIMESTAMPTZ NOT NULL,
      estimated_1rm DOUBLE PRECISION NOT NULL,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS app_state (
      key TEXT PRIMARY KEY,
      value JSONB NOT NULL,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE INDEX IF NOT EXISTS idx_workout_sessions_date
      ON workout_sessions (date DESC);
  `);
}
