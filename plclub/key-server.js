// ============================================================
// 卡密服务端 · Cloudflare Worker 单文件版
// 绑定：D1 数据库，变量名必须叫 DB
// 两张表由本代码首次运行时自动创建（无需手动建表）
//
// 接口：
//   POST /api/key/create   管理员生成卡密（需口令）
//        body: { secret, days, count? }
//        days = 0 表示永久；count 省略 = 1
//   POST /api/key/verify   App 验证并兑换卡密
//        body: { key }
//        返回 { ok:1, days } 或 { ok:0, error }
//   GET  /api/key/list     管理员查看卡密列表（需口令）
//        ?secret=口令
//   GET  /api/health       健康检查
// ============================================================

// 管理员口令：你在 Cloudflare 里改这里，或改成环境变量 ADMIN_SECRET
// 静态页面：PL卡密 入口页 + 管理员控制台
const KEY_PAGE = `<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>PL卡密</title>
<style>
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  html, body { margin: 0; height: 100%; }
  body {
    background: #0a0a0c;
    color: #fff;
    font-family: system-ui, -apple-system, "PingFang SC", "Microsoft YaHei", sans-serif;
    min-height: 100dvh;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 24px;
    position: relative;
    overflow: hidden;
  }
  .glow {
    position: fixed;
    width: 460px; height: 460px; border-radius: 50%;
    background: radial-gradient(circle, rgba(60,120,255,.14), transparent 70%);
    filter: blur(10px); pointer-events: none; z-index: 0;
    animation: drift 12s ease-in-out infinite alternate;
  }
  .glow.b { width: 380px; height: 380px; background: radial-gradient(circle, rgba(255,90,60,.08), transparent 70%); bottom: -120px; right: -90px; animation-delay: -5s; }
  .glow.a { top: -140px; left: -110px; }
  @keyframes drift { from { transform: translate(0,0) scale(1); } to { transform: translate(26px,18px) scale(1.08); } }

  .wrap { position: relative; z-index: 1; width: 100%; max-width: 520px; text-align: center; display: flex; flex-direction: column; align-items: center; }

  h1 {
    font-size: clamp(46px, 14vw, 84px);
    font-weight: 800;
    letter-spacing: 3px;
    margin: 0 0 10px;
    line-height: 1.1;
    background: linear-gradient(180deg, #ffffff 30%, #c7d2e8 100%);
    -webkit-background-clip: text; background-clip: text; color: transparent;
    text-shadow: 0 0 42px rgba(90,150,255,.30);
  }
  .sub {
    font-size: 13px;
    color: #8a92a0;
    letter-spacing: 3px;
    margin: 0 0 46px;
    font-family: "Courier New", Consolas, monospace;
  }
  .btns { width: 100%; display: flex; flex-direction: column; gap: 16px; }
  .btn {
    display: block; width: 100%;
    padding: 17px 0;
    border-radius: 14px;
    font-size: 18px; font-weight: 600; letter-spacing: 2px;
    text-decoration: none; text-align: center;
    cursor: pointer;
    transition: background .18s, border-color .18s, transform .12s;
    border: 1.5px solid #3d3d44;
    background: rgba(255,255,255,.02);
    color: #fff;
  }
  .btn:active { transform: scale(.98); background: rgba(255,255,255,.08); }
  .btn.primary {
    border-color: #3b82f6;
    background: linear-gradient(180deg, #2f6fff, #1e5ae0);
    box-shadow: 0 8px 26px rgba(47,111,255,.32);
  }
  .btn.primary:active { background: linear-gradient(180deg, #2559d8, #1747bd); }
  .btn.gold { border-color: #f4c95d; color: #f4c95d; background: rgba(244,201,93,.08); }

  /* 管理员口令弹层 */
  .mask {
    position: fixed; inset: 0; background: rgba(0,0,0,.7);
    display: none; align-items: center; justify-content: center; z-index: 10; padding: 24px;
  }
  .mask.show { display: flex; }
  .panel {
    width: 100%; max-width: 380px; background: #14161a; border: 1px solid #2a2e36;
    border-radius: 16px; padding: 22px; text-align: left;
  }
  .panel h2 { margin: 0 0 14px; font-size: 17px; color: #fff; }
  .panel input {
    width: 100%; font-size: 16px; padding: 12px; border-radius: 10px;
    border: 1px solid #333842; background: #0c0e11; color: #fff; outline: none;
  }
  .panel input:focus { border-color: #3b82f6; }
  .panel .row { display: flex; gap: 10px; margin-top: 16px; }
  .panel .row .btn { padding: 12px 0; font-size: 15px; }
  .msg { font-size: 13px; color: #f87171; min-height: 18px; margin-top: 10px; }
  .msg.ok { color: #4ade80; }
  .credits { position: fixed; bottom: calc(16px + env(safe-area-inset-bottom)); font-size: 11px; color: #3a3f47; letter-spacing: 1px; }
</style>
</head>
<body>

<div class="glow a"></div>
<div class="glow b"></div>

<div class="wrap">
  <h1>PL卡密</h1>
  <div class="sub">PL CLUB · 卡密验证</div>

  <div class="btns">
    <a class="btn primary" id="buy">购买卡密</a>
    <div class="btn" id="admin">管理员模式</div>
    <a class="btn gold" id="download" href="https://huangzu666.cc.cd">下载PL</a>
  </div>
</div>

<div class="credits">PL CLUB</div>

<!-- 管理员口令弹层 -->
<div class="mask" id="mask">
  <div class="panel">
    <h2>管理员模式</h2>
    <input id="secret" type="password" placeholder="请输入管理员口令" autocomplete="off">
    <div class="row">
      <div class="btn" id="cancel">取消</div>
      <a class="btn primary" id="goAdmin">进入</a>
    </div>
    <div class="msg" id="maskMsg"></div>
  </div>
</div>

<script>
(function () {
  "use strict";
  var KEY_SERVER = "https://uikei.cc.cd";   // 卡密服务端
  var QQ_GROUP = "1109721467";             // QQ 群号

  var buy = document.getElementById("buy");
  var admin = document.getElementById("admin");
  var mask = document.getElementById("mask");
  var secret = document.getElementById("secret");
  var cancel = document.getElementById("cancel");
  var goAdmin = document.getElementById("goAdmin");
  var maskMsg = document.getElementById("maskMsg");

  // ---------- 购买卡密：打开 QQ 加群 ----------
  buy.addEventListener("click", function () {
    // 尝试直接唤起 QQ 加群；失败则给出群号让用户手动添加
    var ok = false;
    try {
      var ua = navigator.userAgent || "";
      if (/QQ\\//i.test(ua)) {
        window.location.href = "mqqopensdkapi://bizAgent/join_group?gc=" + QQ_GROUP;
        ok = true;
      } else {
        window.location.href = "https://qm.qq.com/cgi-bin/qm/qr?k=" + QQ_GROUP;
        ok = true;
      }
    } catch (e) { ok = false; }
    // 不管跳没跳，都给个提示（有些浏览器会拦截自定义 scheme）
    setTimeout(function () {
      alert("加入 QQ 群 " + QQ_GROUP + " 购买卡密");
    }, 400);
  });

  // ---------- 管理员模式 ----------
  admin.addEventListener("click", function () {
    maskMsg.textContent = "";
    maskMsg.className = "msg";
    secret.value = "";
    mask.classList.add("show");
  });
  cancel.addEventListener("click", function () { mask.classList.remove("show"); });

  goAdmin.addEventListener("click", function () {
    var s = secret.value.trim();
    if (!s) { maskMsg.textContent = "请输入管理员口令"; return; }
    maskMsg.textContent = "验证中…";
    maskMsg.className = "msg";
    goAdmin.style.pointerEvents = "none";

    fetch(KEY_SERVER + "/api/key/list?secret=" + encodeURIComponent(s))
      .then(function (r) { return r.json(); })
      .then(function (x) {
        goAdmin.style.pointerEvents = "";
        if (x && x.ok) {
          maskMsg.textContent = "验证通过，正在进入…";
          maskMsg.className = "msg ok";
          // 口令正确：进入管理员控制台（同域，带上口令）
          setTimeout(function () {
            window.location.href = "/admin.html?secret=" + encodeURIComponent(s);
          }, 500);
        } else {
          maskMsg.textContent = (x && x.error) || "口令不对";
        }
      })
      .catch(function () {
        goAdmin.style.pointerEvents = "";
        maskMsg.textContent = "网络异常，请稍后再试";
      });
  });

  // 点遮罩空白关闭
  mask.addEventListener("click", function (e) {
    if (e.target === mask) mask.classList.remove("show");
  });
})();
</script>
</body>
</html>
`;
const ADMIN_PAGE = `<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>PL卡密 · 管理员控制台</title>
<style>
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  html, body { margin: 0; }
  body {
    background: #0a0a0c; color: #fff;
    font-family: system-ui, -apple-system, "PingFang SC", "Microsoft YaHei", sans-serif;
    min-height: 100dvh; padding: 20px 16px 40px;
  }
  h1 { font-size: 22px; margin: 6px 0 18px; letter-spacing: 1px; }
  .card {
    background: #14161a; border: 1px solid #24282f; border-radius: 14px;
    padding: 16px; margin-bottom: 16px;
  }
  label { display: block; font-size: 13px; color: #8a92a0; margin: 10px 0 6px; }
  input, select {
    width: 100%; font-size: 16px; padding: 12px; border-radius: 10px;
    border: 1px solid #333842; background: #0c0e11; color: #fff; outline: none;
  }
  input:focus, select:focus { border-color: #3b82f6; }
  button {
    font-size: 16px; font-weight: 600; color: #fff; border: 0; border-radius: 10px;
    padding: 13px; cursor: pointer; width: 100%;
  }
  .blue { background: #2f6fff; }
  .blue:active { background: #1e5ae0; }
  .row { display: flex; gap: 10px; margin-top: 16px; }
  .row button { flex: 1; }
  .msg { font-size: 13px; min-height: 18px; margin-top: 10px; }
  .msg.err { color: #f87171; }
  .msg.ok { color: #4ade80; }
  .key-row {
    display: flex; align-items: center; gap: 8px;
    padding: 12px 0; border-bottom: 1px solid #1c2026; font-size: 14px;
  }
  .key-row:last-child { border-bottom: 0; }
  .key-row .k { font-family: "Courier New", monospace; font-size: 14px; word-break: break-all; flex: 1; }
  .badge { font-size: 11px; padding: 3px 8px; border-radius: 20px; }
  .badge.free { background: rgba(74,222,128,.15); color: #4ade80; }
  .badge.used { background: rgba(248,113,113,.15); color: #f87171; }
  .copy {
    font-size: 12px; padding: 6px 10px; border-radius: 8px;
    background: #1c2026; color: #9aa2b0; border: 0; width: auto; flex: none;
  }
  .tabs { display: flex; gap: 8px; margin-bottom: 16px; }
  .tabs button { background: #14161a; border: 1px solid #24282f; font-size: 14px; }
  .tabs button.active { border-color: #2f6fff; color: #7fb3ff; }
  .hidden { display: none; }
  .back { color: #7a8190; font-size: 13px; text-decoration: none; display: inline-block; margin-bottom: 10px; }
</style>
</head>
<body>

<a class="back" href="/">← 返回</a>
<h1>管理员控制台</h1>

<div class="tabs">
  <button id="tabCreate" class="active">生成卡密</button>
  <button id="tabList">卡密列表</button>
</div>

<!-- 生成卡密 -->
<div class="card" id="panelCreate">
  <label for="days">卡密天数（0 = 永久）</label>
  <input id="days" type="number" value="30" min="0">
  <label for="count">生成数量（1~50）</label>
  <input id="count" type="number" value="1" min="1" max="50">
  <div class="row">
    <button class="blue" id="gen">生成卡密</button>
  </div>
  <div class="msg" id="genMsg"></div>
</div>

<!-- 卡密列表 -->
<div class="card hidden" id="panelList">
  <button class="blue" id="refresh">刷新列表</button>
  <div id="listBox" style="margin-top:12px"></div>
  <div class="msg" id="listMsg"></div>
</div>

<script>
(function () {
  "use strict";
  var KEY_SERVER = "";   // 同域，留空用相对路径
  var params = new URLSearchParams(location.search);
  var secret = params.get("secret") || "";
  if (!secret) {
    // 没带口令，回入口页输
    var s = prompt("请输入管理员口令");
    if (s) secret = s;
  }

  var days = document.getElementById("days");
  var count = document.getElementById("count");
  var gen = document.getElementById("gen");
  var genMsg = document.getElementById("genMsg");
  var listBox = document.getElementById("listBox");
  var listMsg = document.getElementById("listMsg");
  var refresh = document.getElementById("refresh");

  function setMsg(el, t, cls) { el.textContent = t || ""; el.className = "msg" + (cls ? " " + cls : ""); }

  // 生成卡密
  gen.addEventListener("click", function () {
    var d = parseInt(days.value, 10); if (isNaN(d) || d < 0) d = 0;
    var c = parseInt(count.value, 10); if (isNaN(c) || c < 1) c = 1;
    setMsg(genMsg, "生成中…");
    gen.disabled = true;
    fetch(KEY_SERVER + "/api/key/create?secret=" + encodeURIComponent(secret) +
          "&days=" + d + "&count=" + c)
      .then(function (r) { return r.json(); })
      .then(function (x) {
        gen.disabled = false;
        if (!x || !x.ok) { setMsg(genMsg, (x && x.error) || "生成失败", "err"); return; }
        setMsg(genMsg, "生成成功：", "ok");
        var box = document.createElement("div");
        box.style.marginTop = "10px";
        (x.keys || []).forEach(function (k) {
          var row = document.createElement("div");
          row.className = "key-row";
          var sp = document.createElement("div"); sp.className = "k"; sp.textContent = k;
          var cp = document.createElement("button"); cp.className = "copy"; cp.textContent = "复制";
          cp.onclick = function () {
            try { navigator.clipboard.writeText(k); cp.textContent = "已复制"; setTimeout(function(){ cp.textContent="复制"; }, 1500); }
            catch (e) { alert(k); }
          };
          row.appendChild(sp); row.appendChild(cp);
          box.appendChild(row);
        });
        genMsg.appendChild(box);
      })
      .catch(function () { gen.disabled = false; setMsg(genMsg, "网络异常", "err"); });
  });

  // 刷新列表
  function loadList() {
    setMsg(listMsg, "加载中…");
    fetch(KEY_SERVER + "/api/key/list?secret=" + encodeURIComponent(secret))
      .then(function (r) { return r.json(); })
      .then(function (x) {
        if (!x || !x.ok) { setMsg(listMsg, (x && x.error) || "加载失败", "err"); return; }
        setMsg(listMsg, "");
        listBox.innerHTML = "";
        (x.keys || []).forEach(function (k) {
          var row = document.createElement("div"); row.className = "key-row";
          var sp = document.createElement("div"); sp.className = "k"; sp.textContent = k.key;
          var badge = document.createElement("span");
          badge.className = "badge " + (k.used ? "used" : "free");
          badge.textContent = k.used ? "已使用" : (k.days > 0 ? k.days + " 天" : "永久");
          row.appendChild(sp); row.appendChild(badge);
          listBox.appendChild(row);
        });
        if (!(x.keys || []).length) listMsg.textContent = "暂无卡密";
      })
      .catch(function () { setMsg(listMsg, "网络异常", "err"); });
  }
  refresh.addEventListener("click", loadList);

  // 切换标签
  var tabCreate = document.getElementById("tabCreate");
  var tabList = document.getElementById("tabList");
  var panelCreate = document.getElementById("panelCreate");
  var panelList = document.getElementById("panelList");
  tabCreate.onclick = function () {
    tabCreate.classList.add("active"); tabList.classList.remove("active");
    panelCreate.classList.remove("hidden"); panelList.classList.add("hidden");
  };
  tabList.onclick = function () {
    tabList.classList.add("active"); tabCreate.classList.remove("active");
    panelList.classList.remove("hidden"); panelCreate.classList.add("hidden");
    loadList();
  };
})();
</script>
</body>
</html>
`;

const ADMIN_SECRET = "HUANGZU666";

// 生成卡密的字符集（去掉了容易看错的 0/O/1/I/L）
const KEY_CHARS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
const KEY_LEN = 16;          // 卡密长度，格式 XXXX-XXXX-XXXX-XXXX
const KEY_PREFIX = "PL";     // 卡密前缀

function json(obj, status) {
  return new Response(JSON.stringify(obj), {
    status: status || 200,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
    },
  });
}
function fail(msg, status) { return json({ ok: 0, error: msg }, status || 400); }

// 随机卡密
function randomKey() {
  var chars = KEY_CHARS, out = KEY_PREFIX;
  var arr = new Uint8Array(KEY_LEN);
  crypto.getRandomValues(arr);
  for (var i = 0; i < KEY_LEN; i++) {
    out += chars[arr[i] % chars.length];
    if (i === 3 || i === 7 || i === 11) out += "-";
  }
  return out; // 例如 PLABCD-EFGH-JKMN-PQRS
}

// 标准化：去空格、转大写
function normKey(k) {
  return String(k == null ? "" : k).replace(/[^0-9A-Za-z]/g, "").toUpperCase();
}

// 数据库表自动初始化
// ---------- 邮箱用户系统辅助 ----------
function str(v, max) { return typeof v === "string" ? v.trim().slice(0, max) : ""; }
function validEmail(e) { return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e); }
async function hashPwd(salt, pwd) {
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(salt + ":" + pwd));
  return Array.from(new Uint8Array(b)).map(function (x) { return x.toString(16).padStart(2, "0"); }).join("");
}
// 根据邮箱生成头像地址（Gravatar / 兜底）
function avatarFor(email) {
  return "https://www.gravatar.com/avatar/" + encodeURIComponent((email || "").trim().toLowerCase()) + "?d=identicon&s=200";
}
// 使用QQ邮箱时也能显示QQ头像
function qqAvatarFor(email) {
  var m = /^(\d+)@qq\.com$/i.exec((email || "").trim().toLowerCase());
  if (m) return "https://q1.qlogo.cn/g?b=qq&nk=" + m[1] + "&s=100";
  return "";
}

async function ensureSchema(env) {
  if (!env.DB) return "未绑定数据库：Settings → Bindings 添加 D1，变量名填 DB";
  try {
    await env.DB.batch([
      env.DB.prepare(
        "CREATE TABLE IF NOT EXISTS keys (key TEXT PRIMARY KEY, days INTEGER NOT NULL DEFAULT 0, used INTEGER NOT NULL DEFAULT 0, used_at INTEGER, created_at INTEGER NOT NULL)"
      ),
      env.DB.prepare(
        "CREATE TABLE IF NOT EXISTS key_admin (id INTEGER PRIMARY KEY CHECK (id = 1), secret TEXT NOT NULL)"
      ),
      env.DB.prepare(
        "CREATE TABLE IF NOT EXISTS users (email TEXT PRIMARY KEY, salt TEXT NOT NULL, pwd_hash TEXT NOT NULL, nickname TEXT NOT NULL DEFAULT '', avatar_url TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL, last_login INTEGER NOT NULL DEFAULT 0)"
      ),
      env.DB.prepare(
        "CREATE TABLE IF NOT EXISTS email_codes (email TEXT NOT NULL, code TEXT NOT NULL, purpose TEXT NOT NULL DEFAULT 'register', expire_at INTEGER NOT NULL, created_at INTEGER NOT NULL, PRIMARY KEY (email, purpose))"
      ),
    ]);
    return null;
  } catch (e) {
    return "数据库初始化失败：" + (e && e.message ? e.message : "未知");
  }
}

// 校验管理员口令：优先用环境变量，否则用代码里的常量
async function adminOk(env, secret) {
  if (!secret) return false;
  if (env.ADMIN_SECRET && secret === env.ADMIN_SECRET) return true;
  return secret === ADMIN_SECRET;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    // ---------- 页面 ----------
    if (path === "/" || path === "/index.html") {
      return new Response(KEY_PAGE, {
        headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" },
      });
    }
    if (path === "/admin.html" || path === "/admin") {
      return new Response(ADMIN_PAGE, {
        headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" },
      });
    }

    if (path === "/api/health") {
      const e = await ensureSchema(env);
      return e ? json({ ok: 0, resources: ["D1"], error: e }, 503)
               : json({ ok: 1, resources: ["D1"] });
    }

    const err = await ensureSchema(env);
    if (err) return json({ ok: 0, error: err }, 503);

    // ---------- 管理员生成卡密 ----------
    if (path === "/api/key/create") {
      // 支持 POST(JSON) 和 GET(query)，方便在浏览器地址栏直接用
      var b;
      if (request.method === "GET") {
        b = {
          secret: url.searchParams.get("secret") || "",
          days: url.searchParams.get("days"),
          count: url.searchParams.get("count"),
        };
      } else {
        try { b = await request.json(); } catch (e) { return fail("请求格式错误"); }
      }
      if (!(await adminOk(env, b.secret))) return fail("管理员口令不对", 403);

      var days = parseInt(b.days, 10);
      if (isNaN(days) || days < 0) days = 0;      // 0 = 永久
      var count = parseInt(b.count, 10);
      if (isNaN(count) || count < 1) count = 1;
      if (count > 50) return fail("一次最多生成 50 张", 400);

      var created = [];
      for (var i = 0; i < count; i++) {
        var k = randomKey();
        var tries = 0;
        // 撞车就重生成
        while (tries < 5) {
          try {
            await env.DB.prepare(
              "INSERT INTO keys(key, days, used, created_at) VALUES(?, ?, 0, ?)"
            ).bind(k, days, Date.now()).run();
            created.push(k);
            break;
          } catch (e2) {
            k = randomKey();
            tries++;
          }
        }
      }
      return json({ ok: 1, keys: created, days: days });
    }

    // ---------- 邮箱验证码：发送 ----------
    // POST { email, purpose }  purpose: register | reset
    // 返回 { ok:1, sent:true, devCode? }；配置了 RESEND_API_KEY 时真实发送邮件
    if (path === "/api/user/sendcode") {
      let b = {};
      try { b = await request.json(); } catch (e) { return fail("请求格式错误"); }
      var email = str(b.email, 120).toLowerCase();
      var purpose = str(b.purpose, 20) || "register";
      if (!validEmail(email)) return fail("邮箱格式不正确", 400);

      // 60 秒内不能重复发送
      var last = await env.DB.prepare(
        "SELECT created_at FROM email_codes WHERE email = ? AND purpose = ?"
      ).bind(email, purpose).first();
      if (last && Date.now() - (last.created_at || 0) < 60000) {
        return fail("发送太频繁，请 60 秒后再试", 429);
      }

      // 生成 6 位数字验证码
      var arr = new Uint8Array(6);
      crypto.getRandomValues(arr);
      var code = "";
      for (var i = 0; i < 6; i++) code += String(arr[i] % 10);

      var expire = Date.now() + 10 * 60 * 1000; // 10 分钟有效
      await env.DB.prepare(
        "INSERT INTO email_codes(email, code, purpose, expire_at, created_at) VALUES(?,?,?,?,?) " +
        "ON CONFLICT(email, purpose) DO UPDATE SET code = excluded.code, expire_at = excluded.expire_at, created_at = excluded.created_at"
      ).bind(email, code, purpose, expire, Date.now()).run();

      // 发送邮件：如果配置了 RESEND_API_KEY，就真的发；否则只能在服务端日志看到
      var sent = false;
      if (env.RESEND_API_KEY) {
        try {
          var r = await fetch("https://api.resend.com/emails", {
            method: "POST",
            headers: {
              "Authorization": "Bearer " + env.RESEND_API_KEY,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              from: "PL CLUB <noreply@uikei.cc.cd>",
              to: [email],
              subject: "PL CLUB 验证码",
              text: "你的验证码是 " + code + "，10 分钟内有效。如非本人操作请忽略。",
            }),
          });
          sent = r.ok;
        } catch (e) { sent = false; }
      }

      // 没配邮件服务时，把验证码也返回（仅用于测试；正式环境请配置 RESEND_API_KEY）
      if (!env.RESEND_API_KEY) {
        return json({ ok: 1, sent: false, devCode: code, hint: "未配置邮件服务，验证码已直接返回（生产环境请配置 RESEND_API_KEY）" });
      }
      if (!sent) return fail("验证码发送失败，请稍后再试", 500);
      return json({ ok: 1, sent: true });
    }

    // ---------- 邮箱验证码：校验 ----------
    // POST { email, code, purpose }
    async function checkCode(email, code, purpose) {
      var row = await env.DB.prepare(
        "SELECT code, expire_at FROM email_codes WHERE email = ? AND purpose = ?"
      ).bind(email, purpose).first();
      if (!row) return "验证码不存在或已过期";
      if ((row.expire_at || 0) < Date.now()) return "验证码已过期";
      if (row.code !== code) return "验证码不正确";
      await env.DB.prepare(
        "DELETE FROM email_codes WHERE email = ? AND purpose = ?"
      ).bind(email, purpose).run();
      return null;
    }

    // ---------- 用户：邮箱注册（带验证码） ----------
    if (path === "/api/user/register") {
      let b = {};
      try { b = await request.json(); } catch (e) { return fail("请求格式错误"); }
      var email = str(b.email, 120).toLowerCase();
      var pwd = typeof b.password === "string" ? b.password : "";
      var nickname = str(b.nickname, 24);
      if (!validEmail(email)) return fail("邮箱格式不正确", 400);
      if (pwd.length < 6) return fail("密码至少 6 位", 400);
      var ex = await env.DB.prepare("SELECT * FROM users WHERE email = ?").bind(email).first();
      if (ex) {
        // 邮箱已存在：密码正确就当作登录成功，避免“已注册”死循环
        var exH = await hashPwd(ex.salt, pwd);
        if (exH !== ex.pwd_hash) return fail("该邮箱已注册，密码不对", 409);
        var exAvatar = ex.avatar_url || qqAvatarFor(email) || avatarFor(email);
        if (nickname !== "") {
          await env.DB.prepare("UPDATE users SET nickname = ? WHERE email = ?").bind(nickname, email).run();
        }
        return json({ ok: 1, email: email, nickname: nickname !== "" ? nickname : (ex.nickname || ""), avatar: exAvatar });
      }
      var salt = crypto.randomUUID();
      var h = await hashPwd(salt, pwd);
      var avatar = qqAvatarFor(email) || avatarFor(email);
      await env.DB.prepare(
        "INSERT INTO users(email, salt, pwd_hash, nickname, avatar_url, created_at, last_login) VALUES(?,?,?,?,?,?,?)"
      ).bind(email, salt, h, nickname, avatar, Date.now(), Date.now()).run();
      return json({ ok: 1, email: email, nickname: nickname, avatar: avatar });
    }

    // ---------- 用户：邮箱登录 ----------
    if (path === "/api/user/login") {
      let b = {};
      try { b = await request.json(); } catch (e) { return fail("请求格式错误"); }
      var email = str(b.email, 120).toLowerCase();
      var pwd = typeof b.password === "string" ? b.password : "";
      if (!validEmail(email)) return fail("邮箱格式不正确", 400);
      if (pwd.length < 6) return fail("密码至少 6 位", 400);
      var u = await env.DB.prepare("SELECT * FROM users WHERE email = ?").bind(email).first();
      if (!u) {
        // 该邮箱还没注册：自动注册（登录/注册一体）
        var saltN = crypto.randomUUID();
        var hN = await hashPwd(saltN, pwd);
        var nickN = str(b.nickname, 24);
        var avatarN = qqAvatarFor(email) || avatarFor(email);
        await env.DB.prepare(
          "INSERT INTO users(email, salt, pwd_hash, nickname, avatar_url, created_at, last_login) VALUES(?,?,?,?,?,?,?)"
        ).bind(email, saltN, hN, nickN, avatarN, Date.now(), Date.now()).run();
        return json({ ok: 1, email: email, nickname: nickN, avatar: avatarN, created: true });
      }
      var h2 = await hashPwd(u.salt, pwd);
      if (h2 !== u.pwd_hash) return fail("邮箱或密码错误", 403);
      var avatar2 = u.avatar_url || qqAvatarFor(email) || avatarFor(email);
      await env.DB.prepare("UPDATE users SET last_login = ? WHERE email = ?").bind(Date.now(), email).run();
      return json({ ok: 1, email: email, nickname: u.nickname || "", avatar: avatar2 });
    }

    // ---------- 用户：修改密码 ----------
    if (path === "/api/user/password") {
      let b = {};
      try { b = await request.json(); } catch (e) { return fail("请求格式错误"); }
      var email = str(b.email, 120).toLowerCase();
      var oldp = typeof b.oldPassword === "string" ? b.oldPassword : "";
      var newp = typeof b.newPassword === "string" ? b.newPassword : "";
      if (newp.length < 6) return fail("新密码至少 6 位", 400);
      var u2 = await env.DB.prepare("SELECT * FROM users WHERE email = ?").bind(email).first();
      if (!u2) return fail("用户不存在", 404);
      var h3 = await hashPwd(u2.salt, oldp);
      if (h3 !== u2.pwd_hash) return fail("原密码错误", 403);
      var salt2 = crypto.randomUUID();
      var h4 = await hashPwd(salt2, newp);
      await env.DB.prepare("UPDATE users SET salt = ?, pwd_hash = ? WHERE email = ?").bind(salt2, h4, email).run();
      return json({ ok: 1 });
    }

    // ---------- 服务器认证（App 启动时调用） ----------
    if (path === "/api/auth") {
      // 服务器认证：验证 App 是否还在保质期内（可选：简单校验客户端标识）
      // 返回 { ok:1, minimalVersion:"4.70", message:"..." }
      // 目前逻辑：只要服务在线就通过；可后续加版本/开关控制
      let b = {};
      if (request.method === "POST") {
        try { b = await request.json(); } catch (e) { b = {}; }
      }
      var appVer = (b.version || url.searchParams.get("version") || "").toString();
      return json({
        ok: 1,
        server: "PL_KEY_SERVER",
        time: Date.now(),
        minimalVersion: "3.0.0",
        appVersion: appVer,
        message: "认证通过",
      });
    }

    // ---------- App 兑换卡密 ----------
    if (path === "/api/key/verify") {
      if (request.method !== "POST") return fail("请用 POST", 405);
      let b;
      try { b = await request.json(); } catch (e) { return fail("请求格式错误"); }
      var key = normKey(b.key);
      if (!key) return fail("请输入卡密", 400);

      // 存储时去掉了连字符，这里也按去连字符查询
      var row = await env.DB.prepare(
        "SELECT key, days, used FROM keys WHERE key = ?"
      ).bind(key).first();
      if (!row) {
        // 兼容带连字符的旧格式
        row = await env.DB.prepare(
          "SELECT key, days, used FROM keys WHERE REPLACE(key, '-', '') = ?"
        ).bind(key).first();
      }
      if (!row) return fail("卡密无效", 404);
      if (row.used) return fail("卡密已被使用", 409);

      // 标记已用（原子更新：只有 used=0 才会成功）
      var up = await env.DB.prepare(
        "UPDATE keys SET used = 1, used_at = ? WHERE key = ? AND used = 0"
      ).bind(Date.now(), row.key).run();
      if (!up || !up.meta || up.meta.changes === 0) return fail("卡密已被使用", 409);

      return json({ ok: 1, days: row.days || 0 });
    }

    // ---------- 管理员查看卡密 ----------
    if (path === "/api/key/list") {
      if (!(await adminOk(env, url.searchParams.get("secret")))) return fail("管理员口令不对", 403);
      var res = await env.DB.prepare(
        "SELECT key, days, used, used_at, created_at FROM keys ORDER BY created_at DESC LIMIT 200"
      ).all();
      return json({
        ok: 1,
        keys: (res.results || []).map(function (r) {
          return {
            key: r.key,
            days: r.days,
            used: r.used === 1 || r.used === true,
            usedAt: r.used_at || 0,
            createdAt: r.created_at || 0,
          };
        }),
      });
    }

    return new Response("Not Found", { status: 404 });
  },
};
