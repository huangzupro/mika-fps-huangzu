const http = require('http'), fs = require('fs'), path = require('path'), crypto = require('crypto');

const ROOT = __dirname;
const PORT = process.env.PORT || 8080;
const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'application/javascript; charset=utf-8',
  '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.gif': 'image/gif',
  '.bmp': 'image/bmp', '.tga': 'application/octet-stream', '.spa': 'application/octet-stream',
  '.sph': 'application/octet-stream', '.mp3': 'audio/mpeg', '.m4a': 'audio/mp4',
  '.wav': 'audio/wav', '.vmd': 'application/octet-stream', '.pmx': 'application/octet-stream',
  '.css': 'text/css; charset=utf-8', '.txt': 'text/plain; charset=utf-8'
};

const server = http.createServer((req, res) => {
  let p;
  try { p = decodeURIComponent((req.url || '/').split('?')[0]); } catch (e) { p = '/'; }
  if (p === '/') p = '/枪战-联机.html';
  const file = path.join(ROOT, path.normalize(p).replace(/^(\.\.[\/\\])+/, ''));
  if (!file.startsWith(ROOT)) { res.writeHead(403); return res.end('forbidden'); }
  fs.stat(file, (e, st) => {
    if (e || !st.isFile()) { res.writeHead(404); return res.end('404'); }
    res.writeHead(200, {
      'Content-Type': MIME[path.extname(file).toLowerCase()] || 'application/octet-stream',
      'Cache-Control': 'public, max-age=3600'
    });
    fs.createReadStream(file).pipe(res);
  });
});

const clients = new Map();
let nextId = 1;

function sendFrame(socket, payload, op) {
  op = op || 1;
  if (!socket || socket.destroyed) return;
  const len = payload.length;
  let head;
  if (len < 126) { head = Buffer.alloc(2); head[1] = len; }
  else if (len < 65536) { head = Buffer.alloc(4); head[1] = 126; head.writeUInt16BE(len, 2); }
  else { head = Buffer.alloc(10); head[1] = 127; head.writeBigUInt64BE(BigInt(len), 2); }
  head[0] = 0x80 | op;
  try { socket.write(Buffer.concat([head, payload])); } catch (e) {}
}
function send(c, obj) { sendFrame(c.socket, Buffer.from(JSON.stringify(obj))); }
function broadcast(obj, except) {
  const buf = Buffer.from(JSON.stringify(obj));
  for (const c of clients.values()) if (c.socket !== except) sendFrame(c.socket, buf);
}

server.on('upgrade', (req, socket) => {
  const key = req.headers['sec-websocket-key'];
  if (!key) { socket.destroy(); return; }
  const accept = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write('HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ' + accept + '\r\n\r\n');
  socket.setNoDelay(true);
  const c = { id: nextId++, socket, buf: Buffer.alloc(0), state: null };
  clients.set(socket, c);
  const others = [];
  for (const o of clients.values()) if (o !== c && o.state) others.push(Object.assign({ id: o.id }, o.state));
  send(c, { t: 'hello', id: c.id, others });
  broadcast({ t: 'join', id: c.id }, socket);
  const bye = () => {
    if (!clients.has(socket)) return;
    clients.delete(socket);
    broadcast({ t: 'leave', id: c.id });
    console.log('[ws] -' + c.id + ' total=' + clients.size);
  };
  socket.on('close', bye);
  socket.on('error', bye);
  console.log('[ws] +' + c.id + ' total=' + clients.size);

  let ping = setInterval(() => { try { sendFrame(socket, Buffer.alloc(0), 9); } catch (e) {} }, 25000);
  socket.on('close', () => clearInterval(ping));
});

function onData(c, d) {
  c.buf = Buffer.concat([c.buf, d]);
  for (;;) {
    const b = c.buf;
    if (b.length < 2) return;
    const op = b[0] & 0x0f;
    const masked = (b[1] & 0x80) !== 0;
    let len = b[1] & 0x7f, off = 2;
    if (len === 126) { if (b.length < 4) return; len = b.readUInt16BE(2); off = 4; }
    else if (len === 127) { if (b.length < 10) return; len = Number(b.readBigUInt64BE(2)); off = 10; }
    let mask = null;
    if (masked) { if (b.length < off + 4) return; mask = b.slice(off, off + 4); off += 4; }
    if (b.length < off + len) return;
    const payload = Buffer.from(b.slice(off, off + len));
    if (masked) for (let i = 0; i < len; i++) payload[i] ^= mask[i & 3];
    c.buf = b.slice(off + len);
    if (op === 8) { try { c.socket.end(); } catch (e) {} return; }
    if (op === 10) continue;
    if (op === 9) { sendFrame(c.socket, payload, 10); continue; }
    if (op !== 1) continue;
    let msg;
    try { msg = JSON.parse(payload.toString('utf8')); } catch (e) { continue; }
    handle(c, msg);
  }
}

function handle(c, m) {
  if (m.t === 'state') {
    c.state = { x: +m.x || 0, z: +m.z || 0, ry: +m.ry || 0, hp: +m.hp || 0, gun: !!m.gun };
    broadcast({ t: 'state', id: c.id, x: c.state.x, z: c.state.z, ry: c.state.ry, hp: c.state.hp, gun: c.state.gun }, c.socket);
  } else if (m.t === 'shot') {
    broadcast({ t: 'shot', id: c.id, x: +m.x || 0, z: +m.z || 0, ry: +m.ry || 0 }, c.socket);
  } else if (m.t === 'chat') {
    broadcast({ t: 'chat', id: c.id, text: String(m.text || '').slice(0, 80) });
  }
}

server.listen(PORT, '0.0.0.0', () => {
  console.log('server listening on ' + PORT + ' root=' + ROOT);
});
