
const { Pool } = require('pg');

let pool;

if (process.env.DATABASE_URL) {
  pool = new Pool({
    connectionString: process.env.DATABASE_URL,
    ssl: {
      rejectUnauthorized: false
    }
  });
} else {
  pool = new Pool({
    user: 'postgres',
    host: 'localhost',
    database: 'esl_novelo_db',
    password: 'flinkadmin',
    port: 5432,
  });
}

module.exports = {
  query: (text, params) => pool.query(text, params),
};
