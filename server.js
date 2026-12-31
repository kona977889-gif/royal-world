const express = require("express");
const path = require("path");
const { createClient } = require("@supabase/supabase-js");
const { AccessToken } = require("livekit-server-sdk");

const app = express();
app.use(express.json());
app.use(express.static(__dirname));

app.get("/", (req, res) => {
  res.sendFile(path.join(__dirname, "index.html"));
});

app.get("/config", (req, res) => {
  if (!process.env.SUPABASE_URL || !process.env.SUPABASE_ANON_KEY) {
    return res.status(500).json({ error: "Supabase settings မပြည့်စုံပါ" });
  }
  res.json({
    supabaseUrl: process.env.SUPABASE_URL,
    supabaseAnonKey: process.env.SUPABASE_ANON_KEY
  });
});

// LiveKit token: verify Supabase login and live-room permissions before issuing.
app.post("/getToken", async (req, res) => {
  try {
    const authHeader = req.headers.authorization || "";
    const match = authHeader.match(/^Bearer\s+(.+)$/i);
    if (!match) {
      return res.status(401).json({ error: "အကောင့်ဝင်ရန် လိုအပ်ပါတယ်။" });
    }

    const { SUPABASE_URL, SUPABASE_ANON_KEY, LIVEKIT_API_KEY,
      LIVEKIT_API_SECRET, LIVEKIT_URL } = process.env;

    if (!SUPABASE_URL || !SUPABASE_ANON_KEY) {
      return res.status(500).json({ error: "Supabase settings မပြည့်စုံပါ" });
    }
    if (!LIVEKIT_API_KEY || !LIVEKIT_API_SECRET || !LIVEKIT_URL) {
      return res.status(500).json({ error: "LiveKit settings မပြည့်စုံပါ" });
    }

    const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
      auth: { persistSession: false, autoRefreshToken: false }
    });
    const { data: userData, error: authError } =
      await supabase.auth.getUser(match[1]);

    if (authError || !userData?.user) {
      return res.status(401).json({ error: "အကောင့်အတည်ပြုမရပါ။ ပြန်ဝင်ပါ။" });
    }

    const user = userData.user;
    const liveId = req.body.liveId;
    const roomName = req.body.room;
    if (!liveId || !roomName || roomName !== "rw-" + liveId) {
      return res.status(400).json({ error: "Live အချက်အလက် မမှန်ပါ။" });
    }
    if (String(req.body.identity || "") !== user.id) {
      return res.status(403).json({ error: "အကောင့်အချက်အလက် မကိုက်ညီပါ။" });
    }

    const { data: live, error: liveError } = await supabase
      .from("rw_live_rooms")
      .select("id,host_id,price_units,status")
      .eq("id", liveId)
      .maybeSingle();

    if (liveError || !live || live.status !== "live") {
      return res.status(404).json({ error: "Live ကို မတွေ့ပါ သို့မဟုတ် ပိတ်ထားပါတယ်။" });
    }

    const isHost = live.host_id === user.id;
    if (req.body.isHost === true && !isHost) {
      return res.status(403).json({ error: "Live ပိုင်ရှင်သာ လွှင့်နိုင်ပါတယ်။" });
    }
    if (!isHost && Number(live.price_units || 0) > 0) {
      return res.status(403).json({
        error: "အခပေး Live အတွက် ငွေပေးချေမှုကို Server မှ အတည်ပြုနိုင်သည့်စနစ် မချိတ်ရသေးပါ။"
      });
    }

    const token = new AccessToken(LIVEKIT_API_KEY, LIVEKIT_API_SECRET, {
      identity: user.id,
      ttl: "1h"
    });
    token.addGrant({
      roomJoin: true,
      room: roomName,
      canPublish: isHost,
      canSubscribe: true
    });

    res.json({ token: await token.toJwt(), url: LIVEKIT_URL });
  } catch (error) {
    console.error("LiveKit Error:", error);
    res.status(500).json({ error: "Token ထုတ်ပေးရာတွင် အမှားဖြစ်နေပါတယ်။" });
  }
});

const PORT = process.env.PORT || 10000;
app.listen(PORT, "0.0.0.0", () => {
  console.log("Royal World Server running on " + PORT);
});
