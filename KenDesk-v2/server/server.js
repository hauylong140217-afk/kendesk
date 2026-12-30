/**
 * KenDesk v2 — Clean-Room WebRTC Signaling Server
 * 100% standalone Node.js + WebSocket signaling server.
 * Handles 9-digit peer IDs, session authorization handshakes, and WebRTC SDP/ICE relay.
 */
const http = require('http');
const { WebSocketServer } = require('ws');

const PORT = parseInt(process.env.PORT || '7890', 10);

// Map<peerId, { ws, name, connectedAt }>
const peers = new Map();

function normalizeId(raw) {
  return String(raw || '').replace(/\D/g, '').slice(0, 12);
}

function sendJson(ws, payload) {
  if (ws && ws.readyState === 1) {
    ws.send(JSON.stringify(payload));
  }
}

const server = http.createServer((req, res) => {
  if (req.url === '/health' || req.url === '/') {
    res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(
      JSON.stringify({
        app: 'KenDesk v2 Signaling Server',
        version: '2.0.0',
        status: 'ok',
        onlinePeers: peers.size,
        uptimeSec: Math.floor(process.uptime()),
      })
    );
    return;
  }
  res.writeHead(404);
  res.end('Not found');
});

const wss = new WebSocketServer({ server });

wss.on('connection', (ws) => {
  ws.isAlive = true;
  ws.peerId = null;

  ws.on('pong', () => {
    ws.isAlive = true;
  });

  ws.on('message', (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    const type = msg.type;

    if (type === 'register') {
      const id = normalizeId(msg.id);
      if (id.length < 6) {
        sendJson(ws, { type: 'error', message: 'Invalid peer ID' });
        return;
      }
      // Replace stale socket if same ID reconnects
      const existing = peers.get(id);
      if (existing && existing.ws !== ws) {
        try {
          existing.ws.close(4000, 'Replaced by new connection');
        } catch {}
      }
      ws.peerId = id;
      peers.set(id, {
        ws,
        name: String(msg.name || 'KenDesk PC').slice(0, 64),
        connectedAt: Date.now(),
      });
      sendJson(ws, { type: 'registered', id });
      console.log(`[+] Peer registered: ${id} (${peers.size} online)`);
      return;
    }

    if (!ws.peerId) {
      sendJson(ws, { type: 'error', message: 'Not registered' });
      return;
    }

    const targetId = normalizeId(msg.targetId);
    const target = peers.get(targetId);

    if (type === 'connect-request') {
      if (!target) {
        sendJson(ws, {
          type: 'connect-response',
          fromId: targetId,
          status: 'offline',
        });
        return;
      }
      if (targetId === ws.peerId) {
        sendJson(ws, {
          type: 'connect-response',
          fromId: targetId,
          status: 'self',
        });
        return;
      }
      sendJson(target.ws, {
        type: 'incoming-request',
        fromId: ws.peerId,
        fromName: peers.get(ws.peerId)?.name || 'KenDesk',
        password: msg.password || '',
      });
      return;
    }

    if (type === 'connect-response') {
      if (target) {
        sendJson(target.ws, {
          type: 'connect-response',
          fromId: ws.peerId,
          fromName: peers.get(ws.peerId)?.name || 'KenDesk',
          status: msg.status, // 'accepted' | 'need-password' | 'wrong-password' | 'rejected'
        });
      }
      return;
    }

    if (type === 'signal') {
      if (target) {
        sendJson(target.ws, {
          type: 'signal',
          fromId: ws.peerId,
          data: msg.data,
        });
      }
      return;
    }

    if (type === 'end-session') {
      if (target) {
        sendJson(target.ws, {
          type: 'end-session',
          fromId: ws.peerId,
        });
      }
      return;
    }
  });

  ws.on('close', () => {
    if (ws.peerId) {
      const current = peers.get(ws.peerId);
      if (current && current.ws === ws) {
        peers.delete(ws.peerId);
        console.log(`[-] Peer offline: ${ws.peerId} (${peers.size} online)`);
      }
    }
  });
});

// Keep-alive heartbeat every 25s
const interval = setInterval(() => {
  wss.clients.forEach((ws) => {
    if (!ws.isAlive) {
      ws.terminate();
      return;
    }
    ws.isAlive = false;
    ws.ping();
  });
}, 25000);

wss.on('close', () => clearInterval(interval));

server.listen(PORT, '0.0.0.0', () => {
  console.log(`KenDesk v2 Signaling Server listening on ws://0.0.0.0:${PORT}`);
});
