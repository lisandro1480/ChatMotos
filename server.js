const express = require('express');
const cors = require('cors');
const { AccessToken } = require('livekit-server-sdk');

const app = express();
app.use(cors());
app.use(express.json());

const rooms = new Map();
const TTL_MS = 8 * 60 * 60 * 1000;

function cleanExpired() {
  const now = Date.now();
  for (const [code, room] of rooms.entries()) {
    if (room.expiresAt <= now) rooms.delete(code);
  }
}
function newCode() {
  let code;
  do { code = String(Math.floor(100000 + Math.random() * 900000)); }
  while (rooms.has(code));
  return code;
}
function requireConfig() {
  if (!process.env.LIVEKIT_URL || !process.env.LIVEKIT_API_KEY || !process.env.LIVEKIT_API_SECRET) {
    throw new Error('Faltan variables LIVEKIT_URL / LIVEKIT_API_KEY / LIVEKIT_API_SECRET');
  }
}
async function issueToken(roomName, identity) {
  requireConfig();
  const token = new AccessToken(process.env.LIVEKIT_API_KEY, process.env.LIVEKIT_API_SECRET, {
    identity,
    ttl: '2h'
  });
  token.addGrant({ roomJoin: true, room: roomName, canPublish: true, canSubscribe: true });
  return await token.toJwt();
}

app.get('/health', (_req, res) => res.json({ ok: true, service: 'chatmotos-backend' }));

app.post('/api/rooms', async (req, res) => {
  try {
    cleanExpired();
    const displayName = String(req.body?.name || 'Anfitrión').trim().slice(0, 40);
    const code = newCode();
    const roomName = `chatmotos-${code}`;
    rooms.set(code, { roomName, displayName, expiresAt: Date.now() + TTL_MS });
    const identity = `user-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    const token = await issueToken(roomName, identity);
    res.json({ code, roomName, token, livekitUrl: process.env.LIVEKIT_URL });
  } catch (e) { res.status(500).json({ error: e.message || 'No se pudo crear la sala' }); }
});

app.post('/api/rooms/join', async (req, res) => {
  try {
    cleanExpired();
    const code = String(req.body?.code || '').replace(/\D/g, '').slice(0, 6);
    const displayName = String(req.body?.name || 'Invitado').trim().slice(0, 40);
    const room = rooms.get(code);
    if (!room) return res.status(404).json({ error: 'Código inexistente o vencido' });
    const identity = `user-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    const token = await issueToken(room.roomName, identity);
    res.json({ code, roomName: room.roomName, token, livekitUrl: process.env.LIVEKIT_URL, displayName });
  } catch (e) { res.status(500).json({ error: e.message || 'No se pudo ingresar' }); }
});

const port = process.env.PORT || 10000;
app.listen(port, () => console.log(`CHATMOTOS backend listening on ${port}`));
