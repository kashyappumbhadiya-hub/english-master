// Simple local HTTPS server for testing PWA on mobile
// Run: node server.js
// Then open on phone: https://<your-pc-ip>:8443

const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const PORT = 8080;
const HTTPS_PORT = 8443;
const DIR = __dirname;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.json': 'application/json',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.css': 'text/css',
  '.woff2': 'font/woff2',
  '.webmanifest': 'application/manifest+json',
};

function handler(req, res) {
  // CORS headers for CDN assets
  res.setHeader('Access-Control-Allow-Origin', '*');
  
  let filePath = path.join(DIR, req.url === '/' ? 'index.html' : req.url);
  
  // Security: prevent path traversal
  if (!filePath.startsWith(DIR)) {
    res.writeHead(403);
    res.end('Forbidden');
    return;
  }

  const ext = path.extname(filePath).toLowerCase();
  const contentType = MIME[ext] || 'application/octet-stream';

  fs.readFile(filePath, (err, data) => {
    if (err) {
      if (err.code === 'ENOENT') {
        // SPA fallback — serve index.html for any unmatched route
        fs.readFile(path.join(DIR, 'index.html'), (e2, d2) => {
          if (e2) { res.writeHead(500); res.end('Server Error'); return; }
          res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
          res.end(d2);
        });
      } else {
        res.writeHead(500);
        res.end('Server Error');
      }
      return;
    }
    
    // Cache control
    const cacheControl = ext === '.html' ? 'no-cache' : 'public, max-age=31536000';
    res.writeHead(200, { 
      'Content-Type': contentType,
      'Cache-Control': cacheControl
    });
    res.end(data);
  });
}

// Start HTTP server
const httpServer = http.createServer(handler);
httpServer.listen(PORT, '0.0.0.0', () => {
  const interfaces = require('os').networkInterfaces();
  const ips = [];
  for (const iface of Object.values(interfaces)) {
    for (const info of iface) {
      if (info.family === 'IPv4' && !info.internal) ips.push(info.address);
    }
  }
  
  console.log('\n╔══════════════════════════════════════════════╗');
  console.log('║     📖 English Master — Local Server         ║');
  console.log('╠══════════════════════════════════════════════╣');
  console.log(`║  PC:    http://localhost:${PORT}               ║`);
  ips.forEach(ip => {
    const padded = `http://${ip}:${PORT}`.padEnd(37);
    console.log(`║  📱:    ${padded}║`);
  });
  console.log('╠══════════════════════════════════════════════╣');
  console.log('║  📱 Mobile par chalavu mate:                 ║');
  console.log('║  1. PC ane phone same WiFi par rakhvo        ║');
  console.log('║  2. Phone browser ma upar nu URL type karo   ║');
  console.log('║  3. "Add to Home Screen" tap karo            ║');
  console.log('╚══════════════════════════════════════════════╝\n');
});

// Graceful shutdown
process.on('SIGINT', () => {
  console.log('\n👋 Server stopped.');
  process.exit(0);
});
