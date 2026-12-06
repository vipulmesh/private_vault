const http = require('http');
const fs = require('fs');
const path = require('path');

const port = Number(process.env.RECIPIENT_PORT || 8081);
const publicDir = path.join(__dirname, 'public');
const contentTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
};

http.createServer((request, response) => {
  const pathname = new URL(request.url, 'http://localhost').pathname;
  const requested = pathname === '/' ? 'index.html' : pathname.slice(1);
  const filePath = path.resolve(publicDir, requested);
  if (!filePath.startsWith(path.resolve(publicDir))) {
    response.writeHead(403).end('Forbidden');
    return;
  }
  fs.readFile(filePath, (error, data) => {
    if (error) {
      response.writeHead(error.code === 'ENOENT' ? 404 : 500).end();
      return;
    }
    response.setHeader('Content-Type',
      contentTypes[path.extname(filePath)] || 'application/octet-stream');
    response.end(data);
  });
}).listen(port, '0.0.0.0', () => {
  console.log(`PrivateVault recipient web listening on http://localhost:${port}`);
});
