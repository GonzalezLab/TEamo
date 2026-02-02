
const express = require('express');
const path = require('path');
const { createProxyMiddleware } = require('http-proxy-middleware');
const serveIndex = require('serve-index');

const app = express();

const NODE_PORT = 3001;
const SHINY_PORT = 38421;
const DATA_DIR = path.join(__dirname, 'data');

// ---- /jbrowse_data ----
const jbrowseMiddlewares = [
  express.static(DATA_DIR, {
    setHeaders: (res) => {
      res.setHeader('Accept-Ranges', 'bytes');
    }
  })
];

// Only enable directory listing in development to avoid leaking data in production
if (process.env.NODE_ENV === 'development') {
  jbrowseMiddlewares.push(serveIndex(DATA_DIR));
}

app.use('/jbrowse_data', ...jbrowseMiddlewares);
// ---- / → Shiny ----
app.use(
  '/',
  createProxyMiddleware({
    target: `http://127.0.0.1:${SHINY_PORT}`,
    changeOrigin: true,
    ws: true
  })
);

app.listen(NODE_PORT, '0.0.0.0', () => {
  console.log(`Listening on http://0.0.0.0:${NODE_PORT}`);
});
