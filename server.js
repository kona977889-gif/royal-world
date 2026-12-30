
const express = require("express");
const path = require("path");
const { AccessToken } = require("livekit-server-sdk");

const app = express();

app.use(express.json());
app.use(express.static(__dirname));

app.get("/", (req, res) => {
  res.sendFile(path.join(__dirname, "index.html"));
});

// Supabase ချိတ်ဆက်ရန်
app.get("/config", (req, res) => {
  if (!process.env.SUPABASE_URL || !process.env.SUPABASE_ANON_KEY) {
    return res.status(500).json({
      error: "Supabase settings မပြည့်စုံပါ"
    });
  }

  res.json({
    supabaseUrl: process.env.SUPABASE_URL,
    supabaseAnonKey: process.env.SUPABASE_ANON_KEY
  });
});

// Live ချိတ်ဆက်ရန်
app.post("/getToken", async (req, res) => {
  try {
    const { roomName, participantName } = req.body;

    if (!roomName || !participantName) {
      return res.status(400).json({
        error: "Room name and participant name required"
      });
    }

    const at = new AccessToken(
      process.env.LIVEKIT_API_KEY,
      process.env.LIVEKIT_API_SECRET,
      {
        identity: String(participantName).slice(0, 64),
        ttl: "1h"
      }
    );

    at.addGrant({
      roomJoin: true,
      room: String(roomName),
      canPublish: true,
      canSubscribe: true
    });

    res.json({
      token: await at.toJwt(),
      url: process.env.LIVEKIT_URL
    });

  } catch (error) {
    console.error(error);
    res.status(500).json({
      error: "Token generation failed"
    });
  }
});

const PORT = process.env.PORT || 10000;

app.listen(PORT, "0.0.0.0", () => {
  console.log("Royal World Server running on " + PORT);
});
