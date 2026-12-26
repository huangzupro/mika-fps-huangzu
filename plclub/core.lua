-- ==========================================
-- core.lua —— 核心逻辑 / 工具函数 / 支付与管理员面板
-- 由 main.lua 加载；共享变量与函数已改为全局，避免拆分后失联。
-- ==========================================

-- ==========================================
-- 1. 导入必要的类
-- ==========================================
require "import"
import "android.widget.*"
import "android.view.*"
import "android.graphics.*"
import "android.content.Intent"

-- ==========================================
-- 1.1 卡密联网验证（服务端随机生成，一次性使用）
-- ==========================================
-- 卡密服务端地址：改成你自己的 worker 域名（末尾不要加斜杠）
KEY_SERVER = "https://uikei.cc.cd"

-- 联网验证卡密：回调 cb(ok, days)
function verifyKeyOnline(key, cb)
    key = tostring(key or "")
    if key == "" then
        if cb then cb(false, 0) end
        return
    end

    -- 旧卡密兼容（可选）：HGSM=永久，PLNB=30天
    if key == "HGSM" then if cb then cb(true, 0) end return end
    if key == "PLNB" then if cb then cb(true, 30) end return end

    local url = KEY_SERVER .. "/api/key/verify"
    local body = '{"key":"' .. key:gsub('"', '\\"') .. '"}'

    Thread(function()
        local ok, result = pcall(function()
            local conn = java.net.URL(url).openConnection()
            conn.setRequestMethod("POST")
            conn.setDoOutput(true)
            conn.setConnectTimeout(8000)
            conn.setReadTimeout(8000)
            conn.setRequestProperty("Content-Type", "application/json; charset=utf-8")
            local out = conn.getOutputStream()
            out.write(body:getBytes("UTF-8"))
            out.flush()
            out.close()

            local code = conn.getResponseCode()
            local stream = conn.getInputStream()
            if code >= 400 then stream = conn.getErrorStream() end
            local reader = java.io.BufferedReader(java.io.InputStreamReader(stream, "UTF-8"))
            local sb = java.lang.StringBuilder()
            while true do
                local line = reader.readLine()
                if line == nil then break end
                sb.append(line)
            end
            reader.close()
            conn.disconnect()
            return sb.toString()
        end)

        activity.runOnUiThread(Runnable({
            run = function()
                if not ok or result == nil then
                    if cb then cb(false, 0) end
                    return
                end
                local okFlag = result:find('"ok":%s*1') ~= nil
                local days = tonumber(result:match('"days":%s*(%d+)')) or 0
                if okFlag then
                    if cb then cb(true, days) end
                else
                    if cb then cb(false, 0) end
                end
            end
        }))
    end).start()
end

-- 应用版本号（与 main.lua 关于页保持一致）
APP_VERSION = "4.70"

-- 服务器认证：App 启动时校验，回调 cb(ok, message)
function verifyServerAuth(cb)
    local url = KEY_SERVER .. "/api/auth?version=" .. APP_VERSION
    Thread(function()
        local ok, result = pcall(function()
            local conn = java.net.URL(url).openConnection()
            conn.setConnectTimeout(6000)
            conn.setReadTimeout(6000)
            local code = conn.getResponseCode()
            local stream = conn.getInputStream()
            if code >= 400 then stream = conn.getErrorStream() end
            local reader = java.io.BufferedReader(java.io.InputStreamReader(stream, "UTF-8"))
            local sb = java.lang.StringBuilder()
            while true do
                local line = reader.readLine()
                if line == nil then break end
                sb.append(line)
            end
            reader.close()
            conn.disconnect()
            return sb.toString()
        end)
        activity.runOnUiThread(Runnable({run = function()
            if ok and result ~= nil and result:find('"ok":%s*1') then
                if cb then cb(true, "认证通过") end
            else
                if cb then cb(false, "服务器认证失败，请检查网络") end
            end
        end}))
    end).start()
end

-- 检查更新：打开网页下载页（可用网盘/下载页地址）
-- ==========================================
-- 邮箱用户系统（真实邮箱注册/登录，头像用邮箱头像）
-- ==========================================
-- 通用 POST JSON 请求（后台线程执行，结果回调 cb(ok, dataJson, errorMsg)）
function httpPostJson(url, bodyStr, cb)
    Thread(function()
        local ok, result = pcall(function()
            local conn = java.net.URL(url).openConnection()
            conn.setRequestMethod("POST")
            conn.setDoOutput(true)
            conn.setConnectTimeout(8000)
            conn.setReadTimeout(8000)
            conn.setRequestProperty("Content-Type", "application/json; charset=utf-8")
            local out = conn.getOutputStream()
            out.write(bodyStr:getBytes("UTF-8"))
            out.flush()
            out.close()
            local code = conn.getResponseCode()
            local stream = conn.getInputStream()
            if code >= 400 then stream = conn.getErrorStream() end
            local reader = java.io.BufferedReader(java.io.InputStreamReader(stream, "UTF-8"))
            local sb = java.lang.StringBuilder()
            while true do
                local line = reader.readLine()
                if line == nil then break end
                sb.append(line)
            end
            reader.close()
            conn.disconnect()
            return sb.toString()
        end)
        activity.runOnUiThread(Runnable({run = function()
            if ok and result ~= nil then
                if cb then cb(result:find('"ok":%s*1') ~= nil, result) end
            else
                if cb then cb(false, "") end
            end
        end}))
    end).start()
end

-- 从 JSON 字符串里取值的小工具
function jsonGetString(json, key)
    if not json then return "" end
    return json:match('"' .. key .. '"%s*:%s*"([^"]*)"') or ""
end

-- 邮箱规范化：只填 QQ 号/数字时自动补 @qq.com
function normalizeEmail(e)
    e = tostring(e or ""):gsub("%s", "")
    if e == "" then return "" end
    if not e:find("@") then
        if e:match("^%d+$") then return e .. "@qq.com" end
        return e
    end
    return e:lower()
end

-- 邮箱头像地址：服务端会返回，QQ 邮箱可用 QQ 头像
function avatarUrlForEmail(email)
    email = (email or ""):gsub("%s", ""):lower()
    local qq = email:match("^(%d+)@qq%.com$")
    if qq then
        return "https://q1.qlogo.cn/g?b=qq&nk=" .. qq .. "&s=100"
    end
    return "https://www.gravatar.com/avatar/" .. email .. "?d=identicon&s=200"
end

-- 发送邮箱验证码：cb(ok, json)
function sendEmailCode(email, purpose, cb)
    local body = '{"email":"' .. email:gsub('"', '\\"') .. '"}'
    httpPostJson(KEY_SERVER .. "/api/sendcode", body, cb)
end

function userRegister(email, pwd, nickname, code, cb)
    local body = '{"email":"' .. email:gsub('"', '\\"') .. '","password":"'
        .. pwd:gsub('"', '\\"') .. '","nickname":"' .. nickname:gsub('"', '\\"')
        .. '","code":"' .. tostring(code or ""):gsub('"', '\\"') .. '"}'
    httpPostJson(KEY_SERVER .. "/api/user/register", body, cb)
end

function userLogin(email, pwd, cb)
    local body = '{"email":"' .. email:gsub('"', '\\"') .. '","password":"'
        .. pwd:gsub('"', '\\"') .. '"}'
    httpPostJson(KEY_SERVER .. "/api/user/login", body, cb)
end

-- 下载头像图片到本地缓存，返回本地路径
function downloadAvatar(url, email)
    local ok, path = pcall(function()
        local dir = activity.getFilesDir()
        local f = java.io.File(dir, "avatar_web.png")
        if f.exists() and f.length() > 1000 then return f.getAbsolutePath() end
        local conn = java.net.URL(url).openConnection()
        conn.setConnectTimeout(8000)
        conn.setReadTimeout(8000)
        local input = conn.getInputStream()
        local out = java.io.FileOutputStream(f)
        local buf = bytearray(4096)
        while true do
            local n = input.read(buf)
            if n <= 0 then break end
            out.write(buf, 0, n)
        end
        out.close()
        input.close()
        conn.disconnect()
        return f.getAbsolutePath()
    end)
    if ok and path then return path end
    return nil
end

UPDATE_URL = "https://huangzu666.cc.cd"

-- 打开本地网页文件（文件名放在 Lua 项目目录下，如 pl-key-page.html）
-- 内嵌的 PL卡密 网页（打包后不依赖外部 pl-key-page.html）
PL_KEY_PAGE_HTML = [=[<!DOCTYPE html>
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
      if (/QQ\//i.test(ua)) {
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
]=]

-- 打开本地网页文件；文件不存在时，把内嵌网页写到私有目录再打开
function openLocalHtml(file_name)
    local path = nil
    pcall(function()
        local dir = activity.getLuaDir()
        local f = File(dir, file_name)
        if f ~= nil and f.exists() then path = f.getAbsolutePath() end
    end)
    if path == nil then
        pcall(function()
            local f = File(activity.getFilesDir(), file_name)
            if f ~= nil and f.exists() then path = f.getAbsolutePath() end
        end)
    end
    -- 兜底：把内嵌网页写到应用私有目录（打包后可用）
    if path == nil and file_name == "pl-key-page.html" then
        pcall(function()
            local f = File(activity.getFilesDir(), "pl-key-page.html")
            local out = java.io.FileOutputStream(f)
            out.write(PL_KEY_PAGE_HTML:getBytes("UTF-8"))
            out.close()
            if f.exists() then path = f.getAbsolutePath() end
        end)
    end
    if path == nil then
        showToast("找不到网页文件：" .. file_name)
        return
    end
    pcall(function()
        local intent = Intent(Intent.ACTION_VIEW)
        intent.setDataAndType(Uri.parse("file://" .. path), "text/html")
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        activity.startActivity(intent)
    end)
end
function checkUpdate()
    pcall(function()
        local intent = Intent(Intent.ACTION_VIEW)
        intent.setData(Uri.parse(UPDATE_URL))
        activity.startActivity(intent)
    end)
end

import "android.content.ComponentName"
import "android.os.Handler"
import "android.text.InputType"
import "android.app.AlertDialog"
import "android.app.Notification"
import "android.app.NotificationChannel"
import "android.app.NotificationManager"
import "android.app.PendingIntent"
import "android.graphics.drawable.Drawable"
import "android.graphics.drawable.ColorDrawable"
import "android.graphics.Paint"
import "android.graphics.RectF"
import "android.graphics.BitmapFactory"
import "android.graphics.drawable.BitmapDrawable"
import "android.view.animation.LinearInterpolator"
import "android.graphics.drawable.GradientDrawable"
import "android.view.animation.DecelerateInterpolator"
import "android.view.animation.OvershootInterpolator"
import "android.provider.MediaStore"
import "android.Manifest"
import "android.content.pm.PackageManager"
import "android.os.Build"
import "android.provider.Settings"
import "android.net.Uri"
import "java.text.SimpleDateFormat"
import "java.util.Date"
import "java.util.Locale"
import "android.graphics.PixelFormat"
import "java.util.Random"
import "android.media.MediaPlayer"
import "android.content.Context"
import "android.content.ClipData"
import "android.media.AudioManager"
import "java.io.File"
import "java.io.FileInputStream"
import "java.io.FileOutputStream"

-- ==========================================
-- 2. 全局设置与本地存储初始化
-- ==========================================
actionBar = activity.getActionBar()
if actionBar ~= nil then actionBar.hide() end
activity.getWindow().setStatusBarColor(Color.parseColor("#2B060A"))
-- 窗口底色也设成深色，避免页面切换或异常时闪白
pcall(function()
    activity.getWindow().setBackgroundDrawable(ColorDrawable(0xFF2B060A))
end)

-- 全屏适配：隐藏状态栏和导航栏，内容延伸进刘海/挖孔区
-- safeTop 供各页面顶部留出安全距离，避免顶栏被摄像头挖孔挡住
local _res = activity.getResources()
local _statusId = _res.getIdentifier("status_bar_height", "dimen", "android")
safeTop = 0
if _statusId > 0 then
    safeTop = _res.getDimensionPixelSize(_statusId)
end
if safeTop <= 0 then
    safeTop = math.floor(24 * _res.getDisplayMetrics().density)
end

function applyFullScreen()
    local window = activity.getWindow()
    pcall(function()
        window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS)
    end)
    window.setFlags(
        WindowManager.LayoutParams.FLAG_FULLSCREEN,
        WindowManager.LayoutParams.FLAG_FULLSCREEN
    )
    pcall(function()
        if Build.VERSION.SDK_INT >= 28 then
            local lp = window.getAttributes()
            lp.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            window.setAttributes(lp)
        end
    end)
    local decor = window.getDecorView()
    decor.setSystemUiVisibility(
        View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        | View.SYSTEM_UI_FLAG_FULLSCREEN
        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
        | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
        | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
        | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
    )
    pcall(function()
        window.setStatusBarColor(Color.parseColor("#2B060A"))
        window.setNavigationBarColor(Color.parseColor("#2B060A"))
    end)
end

applyFullScreen()

color_bg = "#2B060A"
color_card = "#4A0D15"
color_text_main = "#FFF4DE"
color_text_sub = "#D8AC9F"
color_accent = "#F4C95D"
color_qq = "#C81D25"
color_wechat = "#1F9D55"
color_vip = "#FFE08A"
color_gold = "#F4C95D"
color_gold_soft = "#FFE6A7"
color_red = "#D62828"
color_red_deep = "#7A0C14"
color_card_inner = "#33080D"
color_border_soft = "#6E2630"
color_button_dark = "#5A1822"

Context = import "android.content.Context"
sp = activity.getSharedPreferences("PLClubData", Context.MODE_PRIVATE)

current_user_name = sp.getString("username", "")
current_game_id = sp.getString("game_id", "") 
current_avatar_index = sp.getInt("avatar", 0)
is_vip = sp.getBoolean("is_vip", false)

-- VIP 有效期：vip_expire = 0 表示永久；否则为 "YYYY-MM-DD HH:MM:SS" 字符串
vip_expire = sp.getString("vip_expire", "0")

function isVipValid()
    if not is_vip then return false end
    if vip_expire == "" or vip_expire == "0" then return true end
    local ey, em, ed, eh, emi, es =
        string.match(vip_expire, "(%d%d%d%d)-(%d%d)-(%d%d) (%d%d):(%d%d):(%d%d)")
    if not ey then return true end
    local expire_ts = 0
    pcall(function()
        local cal = java.util.Calendar.getInstance()
        cal.set(tonumber(ey), tonumber(em) - 1, tonumber(ed),
            tonumber(eh), tonumber(emi), tonumber(es))
        expire_ts = cal.getTimeInMillis()
    end)
    if expire_ts == 0 then return true end
    local now_ts = Date().getTime()
    return now_ts <= expire_ts
end

function isVipPermanent()
    return vip_expire == "" or vip_expire == "0"
end

function vipExpireText()
    if not is_vip then return "" end
    if isVipPermanent() then return T("永久有效") end
    return T("有效期至") .. " " .. tostring(vip_expire)
end

-- 计算 N 天后的 VIP 到期时间字符串
function vipExpireAfterDays(days)
    local out = "0"
    pcall(function()
        local cal = java.util.Calendar.getInstance()
        cal.add(java.util.Calendar.DAY_OF_YEAR, days)
        local f = java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
        out = f.format(cal.getTime())
    end)
    return out
end

-- 反馈/卡密里用到的“天”单位与“条”
_nav_i18n = _nav_i18n or {}
_nav_i18n.en = _nav_i18n.en or {}
_nav_i18n.ja = _nav_i18n.ja or {}

-- 卡密联网验证新增文案
_nav_i18n.en["正在验证…"] = "Verifying..."
_nav_i18n.en["请输入卡密"] = "Please enter key"
_nav_i18n.ja["正在验证…"] = "確認中…"
_nav_i18n.ja["请输入卡密"] = "キーを入力してください"
_nav_i18n.en["卡密已被使用"] = "Key already used"
_nav_i18n.ja["卡密已被使用"] = "キーは使用済みです"
_nav_i18n.en["卡密无效"] = "Invalid key"
_nav_i18n.ja["卡密無効"] = "無効なキーです"
_nav_i18n.en[" 天"] = " days"
_nav_i18n.en["条"] = ""
_nav_i18n.ja[" 天"] = "日"
_nav_i18n.ja["条"] = "件"
_nav_i18n.en["30 天体验"] = "30-day trial"
_nav_i18n.en["写下反馈"] = "Write feedback"
_nav_i18n.en["请把您的建议或遇到的问题告诉我们"] = "Tell us your suggestions or issues"
_nav_i18n.en["没有符合条件的订单"] = "No orders match the filter"
_nav_i18n.ja["30 天体验"] = "30日体験"
_nav_i18n.ja["写下反馈"] = "フィードバックを書く"
_nav_i18n.ja["请把您的建议或遇到的问题告诉我们"] = "ご意見や問題をお聞かせください"
_nav_i18n.ja["没有符合条件的订单"] = "条件に合う注文はありません"
_nav_i18n.en["未填写"] = "Not filled"
_nav_i18n.en["修改联系方式"] = "Edit contact"
_nav_i18n.ja["未填写"] = "未入力"
_nav_i18n.ja["修改联系方式"] = "連絡先を編集"

-- 卡密使用记录：时间|卡密|天数
function parseKeyRecords(raw)
    local list = {}
    for rec in string.gmatch(raw or "", "([^;]+)") do
        local time, key, days = string.match(rec, "([^|]+)|([^|]+)|([^|]+)")
        if time then
            list[#list + 1] = { time = time, key = key or "", days = tonumber(days) or 0 }
        end
    end
    return list
end

function addKeyRecord(key, days)
    local list = parseKeyRecords(sp.getString("key_records", ""))
    list[#list + 1] = { time = getCurrentTime(), key = key, days = days or 0 }
    local parts = {}
    for i = 1, #list do
        parts[#parts + 1] = sanitizeRecordField(list[i].time) .. "|"
            .. sanitizeRecordField(list[i].key) .. "|" .. tostring(list[i].days)
    end
    sp.edit().putString("key_records", table.concat(parts, ";") .. ";").commit()
end

-- 卡密记录弹窗
function showKeyRecordsDialog()
    local list = parseKeyRecords(sp.getString("key_records", ""))
    local dialog = AlertDialog.Builder(activity).create()
    local panel = LinearLayout(activity)
    panel.setOrientation(LinearLayout.VERTICAL)
    panel.setBackgroundDrawable(roundedBg(color_card, 22, color_gold, 1))
    panel.setPadding(dp(22), dp(20), dp(22), dp(16))

    local title = TextView(activity)
    title.setText(T("我的卡密"))
    title.setTextColor(Color.parseColor(color_vip))
    title.setTextSize(18)
    title.setTypeface(nil, Typeface.BOLD)
    panel.addView(title)

    local body = TextView(activity)
    if #list == 0 then
        body.setText(T("暂无卡密记录"))
    else
        local lines = {}
        for i = #list, 1, -1 do
            local d = list[i].days
            lines[#lines + 1] = list[i].time .. "  " .. list[i].key .. "  "
                .. (d > 0 and (d .. T(" 天")) or T("永久"))
        end
        body.setText(table.concat(lines, "\n"))
    end
    body.setTextColor(Color.parseColor(color_text_main))
    body.setTextSize(12)
    body.setLineSpacing(dp(4), 1.2)
    body.setPadding(0, dp(12), 0, 0)
    panel.addView(body)

    local close = TextView(activity)
    close.setText(T("关闭"))
    close.setTextColor(Color.parseColor(color_text_main))
    close.setTextSize(14)
    close.setGravity(Gravity.CENTER)
    close.setBackgroundDrawable(roundedBg(color_card_inner, 22, color_border_soft, 1))
    local lp_close = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(44))
    lp_close.setMargins(0, dp(16), 0, 0)
    panel.addView(close, lp_close)
    close.onClick = function() dialog.dismiss() end

    dialog.setView(panel)
    pcall(function()
        local w = dialog.getWindow()
        w.setBackgroundDrawable(ColorDrawable(0))
        local lp = w.getAttributes()
        lp.width = math.floor(activity.getResources().getDisplayMetrics().widthPixels * 0.88)
        w.setAttributes(lp)
    end)
    dialog.show()
    pcall(function() dialog.getWindow().setBackgroundDrawable(ColorDrawable(0)) end)
end

-- 设置 VIP（days 为 nil/0 表示永久）
function setVip(days)
    days = tonumber(days) or 0
    is_vip = true
    if days > 0 then
        vip_expire = vipExpireAfterDays(days)
    else
        vip_expire = "0"
    end
    sp.edit().putBoolean("is_vip", true).putString("vip_expire", vip_expire).commit()
end

snowEnabled = sp.getBoolean("snow_enabled", true)

price_peiw, price_dailian, price_zhidao, price_guzhi = nil
order_records = sp.getString("order_records", "")

-- ==========================================
-- 1.5 多语言 (i18n)
-- ==========================================
lang = sp.getString("lang", "zh")
LANG_LABEL = { zh = "中文", en = "English", ja = "日本語" }
L = {
    en = {
        ["图片资源检测"] = "Image asset check",
        ["检查图片加载路径"] = "Check image loading paths",
        ["未找到"] = "Not found",
        ["搜索目录："] = "Search paths:",
        ["立即下单"] = "Order now",
        ["上架新订单"] = "List new order",
        ["订单名称"] = "Order name",
        ["订单头像"] = "Order icon",
        ["从相册选择"] = "Choose from gallery",
        ["使用默认头像"] = "Use default icon",
        ["上架"] = "Publish",
        ["面议"] = "Ask",
        ["已上架"] = "Order listed",
        ["名称不能为空"] = "Order name is required",
        ["管理已上架订单"] = "Manage listed orders",
        ["暂无上架订单"] = "No listed orders yet",
        ["删除"] = "Delete",
        ["已删除"] = "Deleted",
        ["头像已选择"] = "Icon selected",
        ["选择失败"] = "Selection failed",
        ["自定义"] = "Custom",
        [" 】\n\n请确认无误。"] = " ]\n\nPlease confirm.",
        ["Blue  Active / 穷 人"] = "Blue  Active / Free user",
        ["PL 电竞俱乐部"] = "PL E-sports Club",
        ["VIP 专属开屏动画"] = "VIP splash animation",
        ["VIP 激活"] = "Activate VIP",
        ["VIP 激活成功！"] = "VIP activated!",
        ["VIP 用户 (已激活)"] = "VIP (active)",
        ["\n【用户】"] = "\n[User] ",
        ["\n【金额】"] = "\n[Amount] ",
        ["\n【项目】"] = "\n[Item] ",
        ["\n【状态】"] = "\n[Status] ",
        ["【时间】"] = "[Time] ",
        ["待确认"] = "Pending",
        ["已确认"] = "Confirmed",
        ["进行中"] = "In progress",
        ["已完成"] = "Completed",
        ["已取消"] = "Cancelled",
        ["修改状态"] = "Change status",
        ["修改订单状态"] = "Change order status",
        ["状态已更新"] = "Status updated",
        ["\n【游戏ID】"] = "\n[Game ID] ",
        ["\n【联系方式】"] = "\n[Contact] ",
        ["联系方式（微信/QQ/手机号）"] = "Contact (WeChat/QQ/phone)",
        ["请先填写联系方式"] = "Please enter contact information",
        ["专属服务价格表"] = "Service price list",
        ["专属电竞服务"] = "ELITE E-SPORTS SERVICE",
        ["二维码已保存到相册"] = "QR saved to gallery",
        ["价格已更新！"] = "Prices updated!",
        ["保存"] = "Save",
        ["保存二维码并打开微信"] = "Save QR & open WeChat",
        ["修改价格"] = "Edit prices",
        ["修改名称"] = "Edit name",
        ["修改和平精英真实ID"] = "Change real game ID",
        ["修改服务价格"] = "Edit service prices",
        ["修改真实ID"] = "Edit real ID",
        ["免费"] = "Free",
        ["关于应用"] = "About",
        ["关闭"] = "Close",
        ["动漫风加载中"] = "Loading in style",
        ["卡密无效！"] = "Invalid key!",
        ["去激活"] = "Unlock now",
        ["取消"] = "Cancel",
        ["地铁保底单"] = "Metro guaranteed run",
        ["完善你的档案"] = "Complete your profile",
        ["完成注册"] = "Finish",
        ["密码错误！"] = "Wrong password!",
        ["账号或密码错误"] = "Wrong account or password",
        ["已强行终止进程"] = "Process terminated",
        ["已选"] = "Selected",
        ["应用名称：PL 电竞俱乐部\n\n开发者：huangzu\n\n版本号：v4.6.19"] = "App: PL E-sports Club\n\nDeveloper: huangzu\n\nVersion: v4.6.19",
        ["开启"] = "Start",
        ["开屏动画"] = "Splash animation",
        ["开通 VIP 解锁 5 款酷炫开屏动画"] = "Unlock 5 cool splash animations with VIP",
        ["强行关闭"] = "Force Close",
        ["当前使用"] = "Current",
        ["微信付款记录"] = "WeChat payment records",
        ["订单记录"] = "Order records",
        ["您已经是 VIP 会员了！"] = "You're already VIP!",
        ["您的和平精英真实ID为：\n\n【 "] = "Your Game for Peace ID:\n\n[ ",
        ["我已完成支付"] = "I've paid",
        ["我知道了"] = "Got it",
        ["打开和平精英"] = "Open Game for Peace",
        ["提升"] = "UPGRADE",
        ["提升开屏动画"] = "Upgrade splash animation",
        ["播放 VIP 专属恶搞特效"] = "Play VIP prank FX",
        ["播放全屏恶搞特效"] = "Play fullscreen prank FX",
        ["支付二维码"] = "Payment QR",
        ["支付成功！已通知客服为您安排服务"] = "Payment successful! Support has been notified.",
        ["订单已提交，等待客服确认"] = "Order submitted. Waiting for support to confirm.",
        ["昵称和真实ID不能为空"] = "Nickname and ID are required",
        ["暂无跳转记录。"] = "No records yet.",
        ["暂无订单记录。"] = "No order records yet.",
        ["更改俱乐部名称"] = "Change club name",
        ["未支付"] = "Unpaid",
        ["未检测到《和平精英》"] = "Game for Peace not found",
        ["未绑定"] = "Not linked",
        ["极限撤离"] = "Extreme extraction",
        ["查看微信跳转记录"] = "WeChat jump records",
        ["查看订单记录"] = "View order records",
        ["欢迎，"] = "Welcome, ",
        ["清空记录"] = "Clear records",
        ["游戏ID: "] = "Game ID: ",
        ["激活"] = "Activate",
        ["点击卡片立即预览"] = "Tap a card to preview instantly",
        ["点击更换头像"] = "Tap to change avatar",
        ["用户"] = "Home",
        ["登录并继续"] = "Log in",
        ["真实ID已更新"] = "Real ID updated",
        ["确认无误"] = "Confirm",
        ["确认订单信息"] = "Confirm order",
        ["确认退出"] = "Confirm logout",
        ["管理员控制台"] = "Admin Console",
        ["管理员模式"] = "Admin mode",
        ["苏尔南清图单，不清不要钱"] = "Sunan clear run, no clear no pay",
        ["苏皖南清图 少一个人全额退款"] = "Sunan clear run (full refund if short)",
        ["警告"] = "Warning",
        ["警告：数据删除中...\n请勿关闭手机！"] = "WARNING: Deleting data...\nDo not turn off your phone!",
        ["记录已清空"] = "Records cleared",
        ["设置"] = "Settings",
        ["该特效会遮挡屏幕并播放高音量音频，确认要开启吗？\n(点击右上角红色按钮可强行关闭)"] = "This covers the screen and plays loud audio. Continue?\n(Tap the red button to force close)",
        ["语言"] = "Language",
        ["语言已切换"] = "Language changed",
        ["请先在设置中绑定真实游戏ID"] = "Bind your real game ID in Settings first",
        ["请先授予悬浮窗权限！"] = "Please grant overlay permission first!",
        ["请输入卡密 (如: HGSM)"] = "Enter key (e.g. HGSM)",
        ["请输入管理员密码"] = "Enter admin password",
        ["请输入账号和密码"] = "Enter account and password",
        ["输入你的俱乐部游戏昵称"] = "Club nickname",
        ["输入卡密解锁 VIP"] = "Enter key to unlock VIP",
        ["输入和平精英真实游戏ID"] = "Real Game for Peace ID",
        ["输入密码"] = "Password",
        ["输入账号/邮箱"] = "Account / email",
        ["返回修改"] = "Back",
        ["进入"] = "Enter",
        ["退出"] = "Log out",
        ["退出后需要重新登录，确定吗？"] = "You'll need to log in again. Continue?",
        ["退出登录"] = "Log out",
        ["退出管理员模式"] = "Exit admin mode",
        ["选择开屏动画"] = "Choose splash animation",
        ["选择语言"] = "Choose language",
        ["随时可以在设置里更改"] = "You can change this later in Settings",
        ["需支付："] = "Amount due: ",
        ["验证身份"] = "Verify identity",
        ["黑门摸金 少于4根金条不付钱"] = "Black Gate loot (no pay if <4 bars)",
        ["黑门摸金 少于四根金条不要钱"] = "Black Gate loot (free if <4 bars)",
        ["默认"] = "Default",
    },
    ja = {
        ["图片资源检测"] = "画像リソース確認",
        ["检查图片加载路径"] = "画像パスを確認",
        ["未找到"] = "見つかりません",
        ["搜索目录："] = "検索パス：",
        ["立即下单"] = "今すぐ注文",
        ["上架新订单"] = "新規受注",
        ["订单名称"] = "注文名",
        ["订单头像"] = "注文アイコン",
        ["从相册选择"] = "アルバムから選択",
        ["使用默认头像"] = "既定のアイコン",
        ["上架"] = "登録",
        ["面议"] = "応談",
        ["已上架"] = "登録しました",
        ["名称不能为空"] = "注文名は必須です",
        ["管理已上架订单"] = "登録済み注文を管理",
        ["暂无上架订单"] = "登録済み注文はありません",
        ["删除"] = "削除",
        ["已删除"] = "削除しました",
        ["头像已选择"] = "アイコンを選択しました",
        ["选择失败"] = "選択に失敗しました",
        ["自定义"] = "カスタム",
        [" 】\n\n请确认无误。"] = " ］\n\n間違いないか確認してください。",
        ["Blue  Active / 穷 人"] = "Blue  Active / 無料会員",
        ["PL 电竞俱乐部"] = "PL eスポーツクラブ",
        ["VIP 专属开屏动画"] = "VIP起動アニメ",
        ["VIP 激活"] = "VIP有効化",
        ["VIP 激活成功！"] = "VIPを有効化しました！",
        ["VIP 用户 (已激活)"] = "VIP（有効）",
        ["\n【用户】"] = "\n【ユーザー】",
        ["\n【金额】"] = "\n【金額】",
        ["\n【项目】"] = "\n【項目】",
        ["\n【状态】"] = "\n【状態】",
        ["【时间】"] = "【時間】",
        ["待确认"] = "確認待ち",
        ["已确认"] = "確認済み",
        ["进行中"] = "進行中",
        ["已完成"] = "完了",
        ["已取消"] = "キャンセル",
        ["修改状态"] = "状態を変更",
        ["修改订单状态"] = "注文状態を変更",
        ["状态已更新"] = "状態を更新しました",
        ["\n【游戏ID】"] = "\n【ゲームID】",
        ["\n【联系方式】"] = "\n【連絡先】",
        ["联系方式（微信/QQ/手机号）"] = "連絡先（WeChat/QQ/電話番号）",
        ["请先填写联系方式"] = "先に連絡先を入力してください",
        ["专属服务价格表"] = "サービス料金表",
        ["专属电竞服务"] = "エリートeスポーツサービス",
        ["二维码已保存到相册"] = "QRをアルバムに保存しました",
        ["价格已更新！"] = "価格を更新しました！",
        ["保存"] = "保存",
        ["保存二维码并打开微信"] = "QRを保存してWeChatを開く",
        ["修改价格"] = "価格を変更",
        ["修改名称"] = "名前を変更",
        ["修改和平精英真实ID"] = "実際のゲームIDを変更",
        ["修改服务价格"] = "サービス価格を変更",
        ["修改真实ID"] = "実IDを変更",
        ["免费"] = "無料",
        ["关于应用"] = "このアプリについて",
        ["关闭"] = "閉じる",
        ["动漫风加载中"] = "スタイリッシュに読み込み中",
        ["卡密无效！"] = "無効なコードです！",
        ["去激活"] = "解除する",
        ["取消"] = "キャンセル",
        ["地铁保底单"] = "メトロ保証ラン",
        ["完善你的档案"] = "プロフィールを完成",
        ["完成注册"] = "完了",
        ["密码错误！"] = "パスワードが違います！",
        ["账号或密码错误"] = "アカウントまたはパスワードが違います",
        ["已强行终止进程"] = "プロセスを強制終了しました",
        ["已选"] = "選択中",
        ["应用名称：PL 电竞俱乐部\n\n开发者：huangzu\n\n版本号：v4.6.19"] = "アプリ名：PL eスポーツクラブ\n\n開発者：huangzu\n\nバージョン：v4.6.19",
        ["开启"] = "開始",
        ["开屏动画"] = "起動アニメ",
        ["开通 VIP 解锁 5 款酷炫开屏动画"] = "VIPで5種のカッコいい起動アニメを解放",
        ["强行关闭"] = "強制終了",
        ["当前使用"] = "現在",
        ["微信付款记录"] = "WeChat支払い記録",
        ["订单记录"] = "注文記録",
        ["您已经是 VIP 会员了！"] = "すでにVIPです！",
        ["您的和平精英真实ID为：\n\n【 "] = "あなたのPUBG Mobile ID：\n\n［ ",
        ["我已完成支付"] = "支払い完了",
        ["我知道了"] = "了解",
        ["打开和平精英"] = "PUBG Mobile を起動",
        ["提升"] = "アップグレード",
        ["提升开屏动画"] = "起動アニメをアップグレード",
        ["播放 VIP 专属恶搞特效"] = "VIPいたずらエフェクト",
        ["播放全屏恶搞特效"] = "全画面いたずらエフェクト",
        ["支付二维码"] = "支払いQR",
        ["支付成功！已通知客服为您安排服务"] = "支払いが完了しました。サポートに通知しました。",
        ["订单已提交，等待客服确认"] = "注文を送信しました。サポートの確認をお待ちください。",
        ["昵称和真实ID不能为空"] = "ニックネームとIDは必須です",
        ["暂无跳转记录。"] = "記録はありません。",
        ["暂无订单记录。"] = "注文記録はありません。",
        ["更改俱乐部名称"] = "クラブ名を変更",
        ["未支付"] = "未払い",
        ["未检测到《和平精英》"] = "PUBG Mobile が見つかりません",
        ["未绑定"] = "未登録",
        ["极限撤离"] = "限界脱出",
        ["查看微信跳转记录"] = "WeChat起動記録",
        ["查看订单记录"] = "注文記録を見る",
        ["欢迎，"] = "ようこそ、",
        ["清空记录"] = "記録を消去",
        ["游戏ID: "] = "ゲームID: ",
        ["激活"] = "有効化",
        ["点击卡片立即预览"] = "カードをタップでプレビュー",
        ["点击更换头像"] = "タップでアバター変更",
        ["用户"] = "ホーム",
        ["登录并继续"] = "ログイン",
        ["真实ID已更新"] = "実IDを更新しました",
        ["确认无误"] = "間違いない",
        ["确认订单信息"] = "注文内容の確認",
        ["确认退出"] = "ログアウト確認",
        ["管理员控制台"] = "管理者コンソール",
        ["管理员模式"] = "管理者モード",
        ["苏尔南清图单，不清不要钱"] = "蘇南クリア（未クリアは無料）",
        ["苏皖南清图 少一个人全额退款"] = "蘇南クリア（人数不足は全額返金）",
        ["警告"] = "警告",
        ["警告：数据删除中...\n请勿关闭手机！"] = "警告：データ削除中...\n電源を切らないでください！",
        ["记录已清空"] = "記録を消去しました",
        ["设置"] = "設定",
        ["该特效会遮挡屏幕并播放高音量音频，确认要开启吗？\n(点击右上角红色按钮可强行关闭)"] = "画面を覆い、大音量で再生されます。開始しますか？\n（赤いボタンで強制終了）",
        ["语言"] = "言語",
        ["语言已切换"] = "言語を変更しました",
        ["请先在设置中绑定真实游戏ID"] = "設定で実際のゲームIDを登録してください",
        ["请先授予悬浮窗权限！"] = "まずオーバーレイ権限を許可してください！",
        ["请输入卡密 (如: HGSM)"] = "コードを入力（例：HGSM）",
        ["请输入管理员密码"] = "管理者パスワードを入力",
        ["请输入账号和密码"] = "アカウントとパスワードを入力",
        ["输入你的俱乐部游戏昵称"] = "クラブのニックネーム",
        ["输入卡密解锁 VIP"] = "コードを入力してVIP解除",
        ["输入和平精英真实游戏ID"] = "PUBG Mobile の実ID",
        ["输入密码"] = "パスワード",
        ["输入账号/邮箱"] = "アカウント / メール",
        ["返回修改"] = "戻る",
        ["进入"] = "入る",
        ["退出"] = "ログアウト",
        ["退出后需要重新登录，确定吗？"] = "再度ログインが必要です。よろしいですか？",
        ["退出登录"] = "ログアウト",
        ["退出管理员模式"] = "管理者モードを終了",
        ["选择开屏动画"] = "起動アニメを選択",
        ["选择语言"] = "言語を選択",
        ["随时可以在设置里更改"] = "設定でいつでも変更できます",
        ["需支付："] = "お支払い額：",
        ["验证身份"] = "本人確認",
        ["黑门摸金 少于4根金条不付钱"] = "黒門ルート（金塊4本未満は無料）",
        ["黑门摸金 少于四根金条不要钱"] = "黒門ルート（金塊4本未満は無料）",
        ["默认"] = "デフォルト",
    },
}

-- 底部五板块 / 新增页面的多语言文案
local _nav_i18n = {
    en = {
        ["首页"] = "Home",
        ["订单"] = "Orders",
        ["客服"] = "Support",
        ["会员"] = "VIP",
        ["我的"] = "Me",
        ["我的订单"] = "My orders",
        ["暂无订单"] = "No orders yet",
        ["下单后会显示在这里"] = "Your orders will appear here",
        ["客服中心"] = "Support center",
        ["服务说明"] = "How it works",
        ["联系方式"] = "Contact",
        ["修改联系方式"] = "Edit contact",
        ["打开微信"] = "Open WeChat",
        ["未填写"] = "Not provided",
        ["会员中心"] = "VIP center",
        ["普通用户"] = "Regular user",
        ["会员权益"] = "VIP benefits",
        ["已激活"] = "Active",
        ["立即激活"] = "Activate now",
        ["您已是 VIP"] = "You are VIP",
        ["选择服务，支付后在应用内确认订单并填写联系方式。"] = "Pick a service, pay, then confirm the order and enter your contact.",
        ["客服确认后开始服务，订单状态可在「订单」中查看。"] = "Support confirms and starts; check status in Orders.",
        ["账号、订单和 VIP 状态仅保存在本机。"] = "Account, orders and VIP status are stored on this device only.",
        ["专属开屏动画"] = "VIP splash animations",
        ["全屏恶搞特效"] = "Full-screen prank FX",
        ["查看订单"] = "View orders",
        ["已保存"] = "Saved",
        ["未检测到微信"] = "WeChat not found",
        ["点击开启"] = "Tap to start",
        ["注册新账号"] = "Create account",
        ["忘记密码"] = "Forgot password",
        ["本机账号："] = "Local account: ",
        ["输入绑定的游戏ID用于验证"] = "Enter your linked game ID to verify",
        ["新密码"] = "New password",
        ["确认新密码"] = "Confirm new password",
        ["重置密码"] = "Reset password",
        ["清空本机账号"] = "Clear local account",
        ["清空"] = "Clear",
        ["本机账号没有游戏ID，请清空账号重新注册"] = "This account has no game ID; clear it and register again",
        ["游戏ID不正确"] = "Incorrect game ID",
        ["密码至少 4 位"] = "Password must be at least 4 characters",
        ["两次密码不一致"] = "Passwords do not match",
        ["密码已重置，请重新登录"] = "Password reset. Please log in again",
        ["清空后本机账号、密码和档案会被删除（订单和 VIP 保留），确定吗？"] = "This deletes the local account, password and profile (orders and VIP are kept). Continue?",
        ["账号已清空，请重新注册"] = "Account cleared. Please register again",
        ["还没有注册账号"] = "No account registered yet",
        ["本机已有账号，注册会用新账号替换它（订单和 VIP 保留），继续吗？"] = "An account already exists. Registering replaces it (orders and VIP are kept). Continue?",
        ["继续"] = "Continue",
    },
    ja = {
        ["首页"] = "ホーム",
        ["订单"] = "注文",
        ["客服"] = "サポート",
        ["会员"] = "VIP",
        ["我的"] = "マイ",
        ["我的订单"] = "注文一覧",
        ["暂无订单"] = "注文はありません",
        ["下单后会显示在这里"] = "注文するとここに表示されます",
        ["客服中心"] = "サポートセンター",
        ["服务说明"] = "ご利用案内",
        ["联系方式"] = "連絡先",
        ["修改联系方式"] = "連絡先を変更",
        ["打开微信"] = "WeChatを開く",
        ["未填写"] = "未入力",
        ["会员中心"] = "VIPセンター",
        ["普通用户"] = "一般ユーザー",
        ["会员权益"] = "VIP特典",
        ["已激活"] = "有効",
        ["立即激活"] = "今すぐ有効化",
        ["您已是 VIP"] = "VIPです",
        ["选择服务，支付后在应用内确认订单并填写联系方式。"] = "サービスを選び、支払い後にアプリで注文を確定し連絡先を入力します。",
        ["客服确认后开始服务，订单状态可在「订单」中查看。"] = "サポート確認後に開始します。注文状況は「注文」で確認できます。",
        ["账号、订单和 VIP 状态仅保存在本机。"] = "アカウント・注文・VIP状態はこの端末にのみ保存されます。",
        ["专属开屏动画"] = "VIP起動アニメ",
        ["全屏恶搞特效"] = "全画面いたずらエフェクト",
        ["查看订单"] = "注文を見る",
        ["已保存"] = "保存しました",
        ["未检测到微信"] = "WeChatが見つかりません",
        ["点击开启"] = "タップして開始",
        ["注册新账号"] = "新規アカウント登録",
        ["忘记密码"] = "パスワードを忘れた",
        ["本机账号："] = "この端末のアカウント：",
        ["输入绑定的游戏ID用于验证"] = "確認用のゲームIDを入力",
        ["新密码"] = "新しいパスワード",
        ["确认新密码"] = "新しいパスワード（確認）",
        ["重置密码"] = "パスワードを再設定",
        ["清空本机账号"] = "端末のアカウントを消去",
        ["清空"] = "消去",
        ["本机账号没有游戏ID，请清空账号重新注册"] = "ゲームIDが未登録です。アカウントを消去して再登録してください",
        ["游戏ID不正确"] = "ゲームIDが正しくありません",
        ["密码至少 4 位"] = "パスワードは4文字以上必要です",
        ["两次密码不一致"] = "パスワードが一致しません",
        ["密码已重置，请重新登录"] = "再設定しました。再度ログインしてください",
        ["清空后本机账号、密码和档案会被删除（订单和 VIP 保留），确定吗？"] = "アカウント・パスワード・プロフィールを削除します（注文とVIPは保持）。よろしいですか？",
        ["账号已清空，请重新注册"] = "アカウントを消去しました。再登録してください",
        ["还没有注册账号"] = "アカウントが登録されていません",
        ["本机已有账号，注册会用新账号替换它（订单和 VIP 保留），继续吗？"] = "既にアカウントがあります。新規登録で置き換えます（注文とVIPは保持）。続けますか？",
        ["继续"] = "続ける",
    },
}
-- 界面优化新增的文案（统一在末尾补一份，避免改动原有语言包结构）
_nav_i18n = _nav_i18n or {}
_nav_i18n.en = _nav_i18n.en or {}
_nav_i18n.ja = _nav_i18n.ja or {}
_nav_i18n.en["VIP 会员"] = "VIP Member"
_nav_i18n.en["普通会员"] = "Member"
_nav_i18n.en["欢迎回来"] = "Welcome back"
_nav_i18n.en["会员中心"] = "VIP Center"
_nav_i18n.en["专属权益已全部解锁"] = "All VIP perks unlocked"
_nav_i18n.en["激活后解锁全部专属特权"] = "Activate to unlock all VIP perks"
_nav_i18n.en["已激活"] = "Activated"
_nav_i18n.en["未解锁"] = "Locked"
_nav_i18n.en["如何获取 VIP？"] = "How to get VIP?"
_nav_i18n.en["联系俱乐部客服领取卡密，激活后即可解锁全部专属权益。"] = "Contact the club support for a key. Activate it to unlock all VIP perks."
_nav_i18n.en["点击循环切换俱乐部头像"] = "Tap to cycle club avatar"
_nav_i18n.en["当前："] = "Current: "
_nav_i18n.en["未设置"] = "Not set"
_nav_i18n.en["中文 / English / 日本語"] = "Chinese / English / Japanese"
_nav_i18n.en["点击关闭"] = "Tap to turn off"
_nav_i18n.en["点击开启"] = "Tap to turn on"
_nav_i18n.en["检查图片加载路径"] = "Check image loading paths"
_nav_i18n.en["仅管理员可用"] = "Admins only"
_nav_i18n.en["如有问题，可在「客服」中联系管理员处理。"] = "If you have any issue, contact support in the Support tab."
_nav_i18n.ja["VIP 会员"] = "VIP会員"
_nav_i18n.ja["普通会员"] = "一般会員"
_nav_i18n.ja["欢迎回来"] = "おかえりなさい"
_nav_i18n.ja["会员中心"] = "VIPセンター"
_nav_i18n.ja["专属权益已全部解锁"] = "特典はすべて解放済み"
_nav_i18n.ja["激活后解锁全部专属特权"] = "有効化すると全特典が解放されます"
_nav_i18n.ja["已激活"] = "有効"
_nav_i18n.ja["未解锁"] = "ロック中"
_nav_i18n.ja["如何获取 VIP？"] = "VIPの入手方法は？"
_nav_i18n.ja["联系俱乐部客服领取卡密，激活后即可解锁全部专属权益。"] = "サポートに連絡してキーを受け取り、有効化で全特典を解放します。"
_nav_i18n.ja["点击循环切换俱乐部头像"] = "タップでクラブアイコン切替"
_nav_i18n.ja["当前："] = "現在："
_nav_i18n.ja["未设置"] = "未設定"
_nav_i18n.ja["中文 / English / 日本語"] = "中国語 / 英語 / 日本語"
_nav_i18n.ja["点击关闭"] = "タップでオフ"
_nav_i18n.ja["点击开启"] = "タップでオン"
_nav_i18n.ja["检查图片加载路径"] = "画像パスを確認"
_nav_i18n.ja["仅管理员可用"] = "管理者専用"
_nav_i18n.ja["如有问题，可在「客服」中联系管理员处理。"] = "問題がある場合は「サポート」から管理者に連絡してください。"

-- 中优先级功能新增文案
_nav_i18n.en["永久有效"] = "Never expires"
_nav_i18n.en["有效期至"] = "Valid until"
_nav_i18n.en["VIP 已激活"] = "VIP activated"
_nav_i18n.en["订单已提交，等待客服确认"] = "Order submitted. Waiting for confirmation."
_nav_i18n.en["订单详情"] = "Order details"
_nav_i18n.en["订单状态更新"] = "Order status updated"
_nav_i18n.en["订单"] = "Order"
_nav_i18n.en["可联系客服"] = "Contact support"
_nav_i18n.en["客服"] = "Support"
_nav_i18n.en["联系方式"] = "Contact"
_nav_i18n.en["复制"] = "Copy"
_nav_i18n.en["已复制"] = "Copied"
_nav_i18n.en["去联系客服"] = "Contact support"
_nav_i18n.en["开通 VIP"] = "VIP Plans"
_nav_i18n.en["选择 VIP 方案"] = "Choose a VIP plan"
_nav_i18n.en["续费"] = "Renew"
_nav_i18n.en["我的卡密"] = "My keys"
_nav_i18n.en["暂无卡密记录"] = "No keys yet"
_nav_i18n.en["卡密记录"] = "Key history"
_nav_i18n.en["已使用"] = "Used"
_nav_i18n.en["兑换"] = "Redeem"
_nav_i18n.en["永久"] = "Lifetime"
_nav_i18n.en["30 天"] = "30 days"
_nav_i18n.en["订单号"] = "Order ID"
_nav_i18n.en["提交"] = "Submit"
_nav_i18n.en["意见反馈"] = "Feedback"
_nav_i18n.en["反馈内容"] = "Your feedback"
_nav_i18n.en["请输入反馈内容"] = "Please enter your feedback"
_nav_i18n.en["感谢反馈！"] = "Thank you for your feedback!"
_nav_i18n.en["反馈记录"] = "Feedback history"
_nav_i18n.en["暂无反馈记录"] = "No feedback yet"
_nav_i18n.en["反馈已提交"] = "Feedback submitted"
_nav_i18n.en["联系方式（可选）"] = "Contact (optional)"
_nav_i18n.en["会员方案"] = "Membership plans"
_nav_i18n.en["立即开通"] = "Activate"
_nav_i18n.en["已激活"] = "Activated"
_nav_i18n.en["订单时间轴"] = "Order timeline"
_nav_i18n.en["时间轴"] = "Timeline"
_nav_i18n.en["当前状态"] = "Current status"
_nav_i18n.en["开始"] = "Start"
_nav_i18n.en["全部"] = "All"
_nav_i18n.en["筛选"] = "Filter"
_nav_i18n.ja["永久有效"] = "無期限"
_nav_i18n.ja["有效期至"] = "有効期限"
_nav_i18n.ja["VIP 已激活"] = "VIPを有効化しました"
_nav_i18n.ja["订单状态更新"] = "注文ステータス更新"
_nav_i18n.ja["订单详情"] = "注文詳細"
_nav_i18n.ja["复制"] = "コピー"
_nav_i18n.ja["已复制"] = "コピーしました"
_nav_i18n.ja["去联系客服"] = "サポートへ"
_nav_i18n.ja["开通 VIP"] = "VIPプラン"
_nav_i18n.ja["选择 VIP 方案"] = "VIPプランを選択"
_nav_i18n.ja["续费"] = "更新"
_nav_i18n.ja["我的卡密"] = "マイキー"
_nav_i18n.ja["暂无卡密记录"] = "キー履歴はありません"
_nav_i18n.ja["卡密记录"] = "キー履歴"
_nav_i18n.ja["已使用"] = "使用済み"
_nav_i18n.ja["兑换"] = "引き換え"
_nav_i18n.ja["永久"] = "永久的"
_nav_i18n.ja["30 天"] = "30日"
_nav_i18n.ja["订单号"] = "注文番号"
_nav_i18n.ja["提交"] = "送信"
_nav_i18n.ja["意见反馈"] = "フィードバック"
_nav_i18n.ja["反馈内容"] = "フィードバック内容"
_nav_i18n.ja["请输入反馈内容"] = "フィードバックを入力してください"
_nav_i18n.ja["感谢反馈！"] = "フィードバックありがとうございます！"
_nav_i18n.ja["反馈记录"] = "フィードバック履歴"
_nav_i18n.ja["暂无反馈记录"] = "履歴はありません"
_nav_i18n.ja["反馈已提交"] = "送信しました"
_nav_i18n.ja["联系方式（可选）"] = "連絡先（任意）"
_nav_i18n.ja["会员方案"] = "会員プラン"
_nav_i18n.ja["立即开通"] = "今すぐ有効化"
_nav_i18n.ja["已激活"] = "有効"
_nav_i18n.ja["订单时间轴"] = "注文タイムライン"
_nav_i18n.ja["时间轴"] = "タイムライン"
_nav_i18n.ja["当前状态"] = "現在のステータス"
_nav_i18n.ja["开始"] = "開始"
_nav_i18n.ja["全部"] = "すべて"
_nav_i18n.ja["筛选"] = "絞り込み"
for code, pack in pairs(_nav_i18n) do
    if L[code] == nil then L[code] = {} end
    for k, v in pairs(pack) do L[code][k] = v end
end

function T(k)
    local pack = L[lang]
    if pack ~= nil and pack[k] ~= nil then return pack[k] end
    return k
end


function reloadPrices()

-- 读取项目图片需要存储权限（没声明就静默失败，不影响 assets 加载）
pcall(function()
    if Build.VERSION.SDK_INT >= 23
        and activity.checkSelfPermission("android.permission.READ_EXTERNAL_STORAGE") ~= PackageManager.PERMISSION_GRANTED then
        activity.requestPermissions({ "android.permission.READ_EXTERNAL_STORAGE" }, 9)
    end
end)
    price_peiw = sp.getString("price_peiw", "￥20/局")
    price_dailian = sp.getString("price_dailian", "￥88/段")
    price_zhidao = sp.getString("price_zhidao", "￥50/时")
    price_guzhi = sp.getString("price_guzhi", T("免费"))
end
reloadPrices()
function showToast(msg)
    Toast.makeText(activity, msg, Toast.LENGTH_SHORT).show()
end

function getAvatarDrawable(index)
    local icons = { 0x0108006b, 0x01080019, 0x0108003b, 0x0108006e }
    return activity.getResources().getDrawable(icons[(index % 4) + 1])
end

function getCurrentTime()
    local sdf = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
    return sdf.format(Date())
end

-- 订单记录用 | 和 ; 分隔，先把用户输入里的分隔符替换掉
function sanitizeRecordField(value)
    return tostring(value or ""):gsub("[;|]", " ")
end

-- 订单状态：记录里保存英文代号，显示时再翻译
ORDER_STATUS_OPTIONS = {
    { id = "pending", label = "待确认" },
    { id = "confirmed", label = "已确认" },
    { id = "processing", label = "进行中" },
    { id = "done", label = "已完成" },
    { id = "cancelled", label = "已取消" },
}

function normalizeOrderStatus(status)
    status = status or ""
    if status == "" then return "pending" end
    for _, opt in ipairs(ORDER_STATUS_OPTIONS) do
        if status == opt.id or status == opt.label or status == T(opt.label) then
            return opt.id
        end
    end
    return status
end

function orderStatusText(status)
    local id = normalizeOrderStatus(status)
    for _, opt in ipairs(ORDER_STATUS_OPTIONS) do
        if opt.id == id then return T(opt.label) end
    end
    return T(tostring(status or ""))
end

-- ==========================================
-- 意见反馈（本地保存）
-- ==========================================
function parseFeedbackRecords(raw)
    local list = {}
    for rec in string.gmatch(raw or "", "([^;]+)") do
        local time, content = string.match(rec, "([^|]+)|(.+)")
        if time and content then
            list[#list + 1] = { time = time, content = content }
        end
    end
    return list
end

function saveFeedbackRecord(content)
    local list = parseFeedbackRecords(sp.getString("feedback_records", ""))
    list[#list + 1] = { time = getCurrentTime(), content = content }
    local parts = {}
    for i = 1, #list do
        parts[#parts + 1] = sanitizeRecordField(list[i].time) .. "|" .. sanitizeRecordField(list[i].content)
    end
    sp.edit().putString("feedback_records", table.concat(parts, ";") .. ";").commit()
    return list
end

-- 意见反馈弹窗
function showFeedbackDialog(records)
    local dialog = AlertDialog.Builder(activity).create()
    local panel = LinearLayout(activity)
    panel.setOrientation(LinearLayout.VERTICAL)
    panel.setBackgroundDrawable(roundedBg(color_card, 22, color_gold, 1))
    panel.setPadding(dp(22), dp(20), dp(22), dp(16))

    local title = TextView(activity)
    title.setText(T("意见反馈"))
    title.setTextColor(Color.parseColor(color_vip))
    title.setTextSize(18)
    title.setTypeface(nil, Typeface.BOLD)
    panel.addView(title)

    local input = EditText(activity)
    styleInput(input)
    input.setHint(T("请输入反馈内容"))
    input.setMinLines(3)
    input.setGravity(Gravity.TOP | Gravity.LEFT)
    local lp_in = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(96))
    lp_in.setMargins(0, dp(14), 0, 0)
    panel.addView(input, lp_in)

    local row = LinearLayout(activity)
    row.setOrientation(LinearLayout.HORIZONTAL)
    row.setPadding(0, dp(16), 0, 0)
    panel.addView(row, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local cancel = TextView(activity)
    cancel.setText(T("取消"))
    cancel.setTextColor(Color.parseColor(color_text_sub))
    cancel.setTextSize(14)
    cancel.setGravity(Gravity.CENTER)
    cancel.setBackgroundDrawable(roundedBg(color_card_inner, 22, color_border_soft, 1))
    local lp_c = LinearLayout.LayoutParams(0, dp(46), 1)
    lp_c.setMargins(0, 0, dp(10), 0)
    row.addView(cancel, lp_c)

    local ok_btn = TextView(activity)
    ok_btn.setText(T("提交"))
    ok_btn.setTextColor(Color.parseColor(color_bg))
    ok_btn.setTextSize(14)
    ok_btn.setTypeface(nil, Typeface.BOLD)
    ok_btn.setGravity(Gravity.CENTER)
    ok_btn.setBackgroundDrawable(roundedBg(color_vip, 22))
    row.addView(ok_btn, LinearLayout.LayoutParams(0, dp(46), 1))

    cancel.onClick = function() dialog.dismiss() end
    ok_btn.onClick = function()
        local content = input.getText().toString()
        if content:match("^%s*$") then
            showToast(T("请输入反馈内容"))
            return
        end
        saveFeedbackRecord(content)
        dialog.dismiss()
        showToast(T("感谢反馈！"))
        loadMainUI("support")
    end

    dialog.setView(panel)
    pcall(function()
        local w = dialog.getWindow()
        w.setBackgroundDrawable(ColorDrawable(0))
        local lp = w.getAttributes()
        lp.width = math.floor(activity.getResources().getDisplayMetrics().widthPixels * 0.88)
        w.setAttributes(lp)
    end)
    dialog.show()
    pcall(function() dialog.getWindow().setBackgroundDrawable(ColorDrawable(0)) end)
end

-- 订单详情弹窗（带状态时间轴）
function showOrderDetailDialog(order)
    local dialog = AlertDialog.Builder(activity).create()
    local panel = LinearLayout(activity)
    panel.setOrientation(LinearLayout.VERTICAL)
    panel.setBackgroundDrawable(roundedBg(color_card, 22, color_gold, 1))
    panel.setPadding(dp(22), dp(20), dp(22), dp(16))

    local title = TextView(activity)
    title.setText(T("订单详情"))
    title.setTextColor(Color.parseColor(color_vip))
    title.setTextSize(18)
    title.setTypeface(nil, Typeface.BOLD)
    panel.addView(title)

    local item_tv = TextView(activity)
    item_tv.setText(order.item)
    item_tv.setTextColor(Color.parseColor(color_text_main))
    item_tv.setTextSize(15)
    item_tv.setTypeface(nil, Typeface.BOLD)
    item_tv.setPadding(0, dp(10), 0, dp(4))
    panel.addView(item_tv)

    local info = TextView(activity)
    info.setText(T("订单号") .. " " .. (order.order_id ~= "" and order.order_id or "—")
        .. "\n" .. T("【时间】") .. order.time
        .. "\n" .. T("【项目】") .. order.item
        .. "\n" .. T("【金额】") .. order.price
        .. "\n" .. T("【状态】") .. orderStatusText(order.status))
    info.setTextColor(Color.parseColor(color_text_sub))
    info.setTextSize(11)
    info.setLineSpacing(dp(3), 1.15)
    panel.addView(info)

    -- 时间轴：提交 → 当前状态
    local tl_title = TextView(activity)
    tl_title.setText(T("订单时间轴"))
    tl_title.setTextColor(Color.parseColor(color_gold_soft))
    tl_title.setTextSize(12)
    tl_title.setTypeface(nil, Typeface.BOLD)
    tl_title.setPadding(0, dp(14), 0, dp(8))
    panel.addView(tl_title)

    local timeline = buildOrderTimeline(order)
    panel.addView(timeline)

    local close = TextView(activity)
    close.setText(T("关闭"))
    close.setTextColor(Color.parseColor(color_text_main))
    close.setTextSize(14)
    close.setGravity(Gravity.CENTER)
    close.setBackgroundDrawable(roundedBg(color_card_inner, 22, color_border_soft, 1))
    local lp_close = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(44))
    lp_close.setMargins(0, dp(14), 0, 0)
    panel.addView(close, lp_close)
    close.onClick = function() dialog.dismiss() end

    dialog.setView(panel)
    pcall(function()
        local w = dialog.getWindow()
        w.setBackgroundDrawable(ColorDrawable(0))
        local lp = w.getAttributes()
        lp.width = math.floor(activity.getResources().getDisplayMetrics().widthPixels * 0.88)
        w.setAttributes(lp)
    end)
    dialog.show()
    pcall(function() dialog.getWindow().setBackgroundDrawable(ColorDrawable(0)) end)
end

-- 订单状态时间轴视图：已到达的节点高亮，未到达的置灰
function buildOrderTimeline(order)
    local box = LinearLayout(activity)
    box.setOrientation(LinearLayout.VERTICAL)

    local current = normalizeOrderStatus(order.status)
    local reached = {}
    local status_flow = { "pending", "confirmed", "processing", "done" }
    local cancelled = (current == "cancelled")
    if cancelled then
        reached["pending"] = true
        reached["cancelled"] = true
    else
        for _, s in ipairs(status_flow) do
            reached[s] = true
            if s == current then break end
        end
    end

    local nodes = {}
    for i, opt in ipairs(ORDER_STATUS_OPTIONS) do
        if opt.id ~= "cancelled" or cancelled then
            nodes[#nodes + 1] = opt
        end
    end
    if cancelled then
        nodes = {}
        for _, opt in ipairs(ORDER_STATUS_OPTIONS) do
            if opt.id == "pending" or opt.id == "cancelled" then
                nodes[#nodes + 1] = opt
            end
        end
    end

    for i, opt in ipairs(nodes) do
        local active = reached[opt.id] == true or opt.id == current
        local row = LinearLayout(activity)
        row.setOrientation(LinearLayout.HORIZONTAL)
        row.setGravity(Gravity.CENTER_VERTICAL)

        local dot = TextView(activity)
        dot.setText(active and "●" or "○")
        dot.setTextColor(Color.parseColor(active and color_accent or color_border_soft))
        dot.setTextSize(11)
        dot.setGravity(Gravity.CENTER)
        row.addView(dot, LinearLayout.LayoutParams(dp(18), dp(18)))

        local label = TextView(activity)
        label.setText(T(opt.label))
        label.setTextColor(Color.parseColor(active and color_text_main or color_text_sub))
        label.setTextSize(12)
        label.setTypeface(nil, active and Typeface.BOLD or nil)
        label.setPadding(dp(8), 0, 0, 0)
        row.addView(label, LinearLayout.LayoutParams(0, -2, 1))

        local ttv = TextView(activity)
        local tstr = ""
        if opt.id == "pending" then
            tstr = order.time or ""
        elseif opt.id == current then
            tstr = order.status_time or ""
        end
        ttv.setText(tstr ~= "" and tstr or " ")
        ttv.setTextColor(Color.parseColor(color_text_sub))
        ttv.setTextSize(9)
        row.addView(ttv)

        local lp_row = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, dp(26))
        box.addView(row, lp_row)
    end
    return box
end

-- 新记录：时间|用户|游戏ID|联系方式|项目|金额|状态|状态时间|订单号
-- 兼容旧记录：时间|用户|项目|金额 或 时间|用户|项目|金额|状态
function parseOrderRecords(raw)
    local list = {}
    for record in string.gmatch(raw or "", "([^;]+)") do
        local time, user, game_id, contact, item, price, status, status_time, oid =
            string.match(record, "([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]*)|([^|]*)")
        if not time then
            local t, u, i, p, s = string.match(record, "([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)")
            if t then
                time, user, item, price, status = t, u, i, p, s
            else
                time, user, item, price = string.match(record, "([^|]+)|([^|]+)|([^|]+)|([^|]+)")
            end
        end
        if time then
            list[#list + 1] = {
                time = time,
                user = user or "",
                game_id = game_id or "",
                contact = contact or "",
                item = item or "",
                price = price or "",
                status = status or "pending",
                status_time = status_time or "",
                order_id = oid or "",
            }
        end
    end
    return list
end

function encodeOrderRecord(order)
    return sanitizeRecordField(order.time)
        .. "|" .. sanitizeRecordField(order.user)
        .. "|" .. sanitizeRecordField(order.game_id)
        .. "|" .. sanitizeRecordField(order.contact)
        .. "|" .. sanitizeRecordField(order.item)
        .. "|" .. sanitizeRecordField(order.price)
        .. "|" .. sanitizeRecordField(normalizeOrderStatus(order.status))
        .. "|" .. sanitizeRecordField(order.status_time or "")
        .. "|" .. sanitizeRecordField(order.order_id or "")
end

-- ==========================================
-- 本地通知（订单状态变化提醒）
-- ==========================================
function ensureNotificationPermission()
    pcall(function()
        if Build.VERSION.SDK_INT >= 33 then
            if activity.checkSelfPermission("android.permission.POST_NOTIFICATIONS")
                ~= 0 then
                activity.requestPermissions({ "android.permission.POST_NOTIFICATIONS" }, 10)
            end
        end
    end)
end

-- 发送一条本地通知（失败时静默回退为 Toast）
function sendLocalNotification(title, text)
    local ok = pcall(function()
        local builder = Notification.Builder(activity,
            activity.getApplicationContext())
        pcall(function() builder.setChannelId("pl_orders") end)
        builder.setContentTitle(title)
        builder.setContentText(text)
        pcall(function() builder.setSmallIcon(android.R.drawable.ic_dialog_info) end)
        pcall(function() builder.setAutoCancel(true) end)
        local intent = Intent(activity, activity.getClass())
        pcall(function() intent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP) end)
        pcall(function()
            local pi = PendingIntent.getActivity(activity, 0, intent, 0)
            builder.setContentIntent(pi)
        end)
        local nm = activity.getSystemService(Context.NOTIFICATION_SERVICE)
        pcall(function()
            if Build.VERSION.SDK_INT >= 26 then
                local ch = NotificationChannel("pl_orders", "订单提醒",
                    NotificationManager.IMPORTANCE_DEFAULT)
                nm.createNotificationChannel(ch)
            end
        end)
        nm.notify(1001, builder.build())
    end)
    if not ok then
        pcall(function() showToast(title .. "：" .. text) end)
    end
end

-- 订单变化时提醒用户（同一状态变化只提醒一次）
function notifyOrderUpdate(order)
    if order == nil then return end
    if not hasOrderUpdate(order) then return end
    sendLocalNotification(T("订单状态更新"),
        T("订单") .. " " .. (order.item or "") .. " · " .. orderStatusText(order.status))
    markOrderSeen(order)
end

-- 生成订单号：PL + 时间数字 + 3 位随机数
function makeOrderId()
    local d = Date()
    local f = SimpleDateFormat("yyMMddHHmmss", Locale.getDefault())
    return "PL" .. tostring(f.format(d)) .. string.format("%03d", Random().nextInt(1000))
end

-- 订单是否产生新变化（与上次看到的状态/时间对比，按订单号分别记录）
local function orderSeenKey(order)
    local id = order.order_id or ""
    if id == "" then id = order.time or "" end
    return id .. "#" .. normalizeOrderStatus(order.status) .. "#" .. (order.status_time or "")
end

function hasOrderUpdate(order)
    local id = order.order_id or order.time or ""
    if id == "" then return false end
    local seen = sp.getString("seen_order_" .. id, "")
    return seen ~= orderSeenKey(order)
end

-- 标记订单已读，之后不再提醒
function markOrderSeen(order)
    local id = order.order_id or order.time or ""
    if id == "" then return end
    sp.edit().putString("seen_order_" .. id, orderSeenKey(order)).commit()
end

function saveOrderRecords(list)
    local parts = {}
    for i = 1, #list do
        parts[#parts + 1] = encodeOrderRecord(list[i])
    end
    order_records = #parts > 0 and (table.concat(parts, ";") .. ";") or ""
    sp.edit().putString("order_records", order_records).commit()
end

function formatOrderRecord(order)
    local text = T("【时间】") .. order.time .. T("\n【用户】") .. order.user
    if order.game_id ~= "" then
        text = text .. T("\n【游戏ID】") .. order.game_id
    end
    if order.contact ~= "" then
        text = text .. T("\n【联系方式】") .. order.contact
    end
    text = text .. T("\n【项目】") .. order.item .. T("\n【金额】") .. order.price
    text = text .. T("\n【状态】") .. orderStatusText(order.status)
    return text
end

-- 管理员查看订单，并逐单修改状态
function showOrderRecordsDialog()
    local dialog_view = LinearLayout(activity)
    dialog_view.setOrientation(LinearLayout.VERTICAL)
    dialog_view.setBackgroundColor(Color.parseColor(color_card))
    dialog_view.setPadding(50, 50, 50, 50)

    local tv_d_title = TextView(activity)
    tv_d_title.setText(T("订单记录"))
    tv_d_title.setTextColor(Color.parseColor(color_accent))
    tv_d_title.setTextSize(20)
    tv_d_title.setTypeface(nil, Typeface.BOLD)
    tv_d_title.setPadding(0, 0, 0, 20)
    dialog_view.addView(tv_d_title)

    local orders = parseOrderRecords(order_records)
    local scroll = ScrollView(activity)
    local list_view = LinearLayout(activity)
    list_view.setOrientation(LinearLayout.VERTICAL)
    scroll.addView(list_view)
    dialog_view.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 600))

    if #orders == 0 then
        local empty_view = TextView(activity)
        empty_view.setText(T("暂无订单记录。"))
        empty_view.setTextColor(Color.parseColor(color_text_main))
        empty_view.setTextSize(14)
        list_view.addView(empty_view)
    else
        for _, order in ipairs(orders) do
            local current_order = order
            local record_view = LinearLayout(activity)
            record_view.setOrientation(LinearLayout.VERTICAL)
            record_view.setBackgroundDrawable(roundedBg(color_bg, 12))
            record_view.setPadding(20, 20, 20, 20)
            local lp_record = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
            lp_record.setMargins(0, 0, 0, 20)
            list_view.addView(record_view, lp_record)

            local record_text = TextView(activity)
            record_text.setTextColor(Color.parseColor(color_text_main))
            record_text.setTextSize(14)
            record_text.setText(formatOrderRecord(current_order))
            record_view.addView(record_text)

            local btn_state = Button(activity)
            btn_state.setText(T("修改状态") .. "：" .. orderStatusText(current_order.status))
            btn_state.setTextColor(Color.WHITE)
            btn_state.setBackgroundColor(Color.parseColor(color_qq))
            btn_state.onClick = function()
                local status_view = LinearLayout(activity)
                status_view.setOrientation(LinearLayout.VERTICAL)
                status_view.setPadding(30, 30, 30, 30)
                local status_dialog = AlertDialog.Builder(activity)
                    .setTitle(T("修改订单状态")).setView(status_view).create()

                for _, opt in ipairs(ORDER_STATUS_OPTIONS) do
                    local status_id = opt.id
                    local status_label = opt.label
                    local btn_status = Button(activity)
                    btn_status.setText(T(status_label))
                    btn_status.setTextColor(Color.WHITE)
                    if normalizeOrderStatus(current_order.status) == status_id then
                        btn_status.setBackgroundColor(Color.parseColor(color_wechat))
                    else
                        btn_status.setBackgroundColor(Color.parseColor(color_button_dark))
                    end
                    btn_status.onClick = function()
                        current_order.status = status_id
                        current_order.status_time = getCurrentTime()
                        saveOrderRecords(orders)
                        notifyOrderUpdate(current_order)
                        record_text.setText(formatOrderRecord(current_order))
                        btn_state.setText(T("修改状态") .. "：" .. orderStatusText(current_order.status))
                        status_dialog.dismiss()
                        showToast(T("状态已更新"))
                    end
                    status_view.addView(btn_status, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 90))
                end
                status_dialog.show()
            end
            record_view.addView(btn_state, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 80))
        end
    end

    local btn_layout = LinearLayout(activity)
    btn_layout.setOrientation(LinearLayout.HORIZONTAL)
    dialog_view.addView(btn_layout, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local btn_clear = Button(activity)
    btn_clear.setText(T("清空记录"))
    btn_clear.setTextColor(Color.WHITE)
    btn_clear.setBackgroundColor(Color.parseColor("#D32F2F"))
    btn_layout.addView(btn_clear, LinearLayout.LayoutParams(0, 100, 1))

    local btn_close = Button(activity)
    btn_close.setText(T("关闭"))
    btn_close.setTextColor(Color.WHITE)
    btn_close.setBackgroundColor(Color.parseColor(color_button_dark))
    local lp_close = LinearLayout.LayoutParams(0, 100, 1)
    lp_close.setMargins(20, 0, 0, 0)
    btn_layout.addView(btn_close, lp_close)

    local dialog = AlertDialog.Builder(activity, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        .setView(dialog_view).create()
    dialog.getWindow().setBackgroundDrawable(ColorDrawable(0x00000000))

    btn_close.onClick = function() dialog.dismiss() end
    btn_clear.onClick = function()
        sp.edit().putString("order_records", "").commit()
        order_records = ""
        showToast(T("记录已清空"))
        dialog.dismiss()
    end
    dialog.show()
end

-- 【图片加载】：assets → 资源ID → 手机多目录自动搜索（带缓存）
image_path_cache = {}
image_search_roots = nil

function listDirNames(dir_path)
    local names = {}
    pcall(function()
        local dir = File(dir_path)
        if not dir.exists() or not dir.isDirectory() then return end
        local arr = dir.list()
        if arr == nil then return end
        pcall(function()
            for i = 1, #arr do names[#names + 1] = arr[i] end
        end)
        if #names == 0 then
            pcall(function()
                for i = 0, arr.length - 1 do names[#names + 1] = arr[i] end
            end)
        end
    end)
    return names
end

function searchImageDir(dir_path, target, depth)
    if depth < 0 then return nil end
    local names = listDirNames(dir_path)
    for i = 1, #names do
        if string.lower(names[i]) == string.lower(target) then
            return dir_path .. "/" .. names[i]
        end
    end
    if depth > 0 then
        for i = 1, #names do
            local full = dir_path .. "/" .. names[i]
            local is_dir = false
            pcall(function() is_dir = File(full).isDirectory() end)
            if is_dir then
                local hit = searchImageDir(full, target, depth - 1)
                if hit ~= nil then return hit end
            end
        end
    end
    return nil
end

function getImageRoots()
    if image_search_roots ~= nil then return image_search_roots end
    local roots = {}
    local function add(p)
        if p == nil then return end
        p = tostring(p)
        if p ~= "" and p ~= "null" then roots[#roots + 1] = p end
    end
    pcall(function() add(activity.getLuaDir()) end)
    pcall(function() add(activity.getFilesDir()) end)
    pcall(function() add(activity.getExternalFilesDir(nil)) end)
    -- 只保留项目目录和旧工程目录，不再扫描相册、下载等公共目录
    add("/storage/emulated/0/AndLua/project/PL电竞")
    add("/storage/emulated/0/AndLua/PL电竞")
    image_search_roots = roots
    return roots
end

function findImagePath(file_name)
    local cached = image_path_cache[file_name]
    if cached ~= nil then
        if cached == false then return nil end
        return cached
    end
    local roots = getImageRoots()
    for i = 1, #roots do
        local hit = searchImageDir(roots[i], file_name, 2)
        if hit ~= nil then
            image_path_cache[file_name] = hit
            return hit
        end
    end
    image_path_cache[file_name] = false
    return nil
end

function drawableFromFile(path)
    local d = nil
    pcall(function() d = Drawable.createFromPath(path) end)
    if d ~= nil then return d end
    pcall(function()
        local fis = FileInputStream(File(path))
        d = Drawable.createFromStream(fis, path)
        fis.close()
    end)
    if d ~= nil then return d end
    pcall(function()
        local bmp = BitmapFactory.decodeFile(path)
        if bmp ~= nil then d = BitmapDrawable(bmp) end
    end)
    return d
end

function nameVariants(imgName)
    local list = {}
    if string.find(imgName, "%.") then
        list[#list + 1] = imgName
        local noext = string.gsub(imgName, "%.[%w]+$", "")
        if noext ~= imgName then
            list[#list + 1] = noext .. ".png"
            list[#list + 1] = noext .. ".jpg"
            list[#list + 1] = noext .. ".webp"
        end
    else
        list[#list + 1] = imgName .. ".png"
        list[#list + 1] = imgName .. ".jpg"
        list[#list + 1] = imgName .. ".jpeg"
        list[#list + 1] = imgName .. ".webp"
        list[#list + 1] = imgName
    end
    return list
end

function findImagePathAny(imgName)
    local variants = nameVariants(imgName)
    for i = 1, #variants do
        local p = findImagePath(variants[i])
        if p ~= nil then return p end
    end
    return nil
end

function loadLocalImage(imgName)
    local variants = nameVariants(imgName)

    -- 1) assets：多后缀 + 常见子目录
    for v = 1, #variants do
        local base = variants[v]
        local candidates = { base, "images/" .. base, "img/" .. base,
                             "res/" .. base, "res/drawable/" .. base, "drawable/" .. base }
        for i = 1, #candidates do
            local ok, d = pcall(function()
                local inputStream = activity.getAssets().open(candidates[i])
                local dd = Drawable.createFromStream(inputStream, candidates[i])
                inputStream.close()
                return dd
            end)
            if ok and d ~= nil then return d end
        end
    end

    -- 2) 打包进 res/drawable 的资源
    local res_d = nil
    pcall(function()
        local noext = string.gsub(imgName, "%.[%w]+$", "")
        local resId = activity.getResources().getIdentifier(noext, "drawable", activity.getPackageName())
        if resId ~= 0 then res_d = activity.getResources().getDrawable(resId) end
    end)
    if res_d ~= nil then return res_d end

    -- 3) 到手机目录里找（结果缓存，避免每次重复扫描）
    local path = findImagePathAny(imgName)
    if path ~= nil then
        local d = drawableFromFile(path)
        if d ~= nil then return d end
    end
    return nil
end

IMAGE_KEYS = { "emblem.png", "avatar.png", "a.png", "s.png", "d.png", "f.png", "x.png", "zf.png" }

function imageDiagnostics()
    local lines = {}
    for i = 1, #IMAGE_KEYS do
        local p = findImagePathAny(IMAGE_KEYS[i])
        lines[#lines + 1] = IMAGE_KEYS[i] .. " → " .. (p or T("未找到"))
    end
    local roots = getImageRoots()
    local tail = {}
    for i = 1, math.min(#roots, 5) do tail[#tail + 1] = roots[i] end
    return table.concat(lines, "\n") .. "\n\n" .. T("搜索目录：") .. "\n" .. table.concat(tail, "\n")
end

-- ==========================================
-- 自定义上架订单（管理员添加，数据本地保存）
-- ==========================================
custom_orders = {}
pending_order_avatar = nil
add_order_preview_view = nil

function loadCustomOrders()
    custom_orders = {}
    local raw = sp.getString("custom_orders", "")
    if raw == nil or raw == "" then return end
    for line in string.gmatch(raw, "[^\n]+") do
        local name, avatar = string.match(line, "^([^|]*)|(.*)$")
        if name ~= nil and name ~= "" then
            table.insert(custom_orders, { name = name, avatar = avatar or "" })
        end
    end
end

function saveCustomOrders()
    local parts = {}
    for i = 1, #custom_orders do
        parts[#parts + 1] = custom_orders[i].name .. "|" .. (custom_orders[i].avatar or "")
    end
    sp.edit().putString("custom_orders", table.concat(parts, "\n")).commit()
end

loadCustomOrders()

-- 相册选图回调（AndLua 会调用这个全局函数）
function onActivityResult(requestCode, resultCode, data)
    if requestCode ~= 1001 then return end
    if resultCode ~= -1 or data == nil then return end
    local ok, err = pcall(function()
        local uri = data.getData()
        if uri == nil then return end
        local input = activity.getContentResolver().openInputStream(uri)
        local bmp = BitmapFactory.decodeStream(input)
        input.close()
        if bmp == nil then return end

        local w, h = bmp.getWidth(), bmp.getHeight()
        local max_side = math.max(w, h)
        if max_side > 640 then
            local s = 640 / max_side
            bmp = Bitmap.createScaledBitmap(bmp, math.floor(w * s), math.floor(h * s), true)
        end

        local file = File(activity.getFilesDir(), "order_avatar_" .. os.time() .. ".png")
        local out = FileOutputStream(file)
        bmp.compress(Bitmap.CompressFormat.PNG, 95, out)
        out.close()

        pending_order_avatar = file.getAbsolutePath()
        showToast(T("头像已选择"))
        if add_order_preview_view ~= nil then
            local d = drawableFromFile(pending_order_avatar)
            if d ~= nil then add_order_preview_view.setImageDrawable(d) end
        end
    end)
    if not ok then showToast(T("选择失败") .. ": " .. tostring(err)) end
end

function DrawableToBitmap(drawable)
    if not drawable then return nil end
    local width = drawable.getIntrinsicWidth()
    local height = drawable.getIntrinsicHeight()
    if width <= 0 then width = 300 end
    if height <= 0 then height = 300 end
    local bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    local canvas = Canvas(bitmap)
    drawable.setBounds(0, 0, width, height)
    drawable.draw(canvas)
    return bitmap
end

-- showLoginScreen：显示登录界面（全局函数，在 main.lua 中定义）
-- showRegisterScreen：显示注册界面（全局函数，在 main.lua 中定义）
-- loadMainUI：加载主界面（全局函数，在 main.lua 中定义）
-- showAdminPanel：显示管理员面板（全局函数，在 main.lua 中定义）

-- ==========================================
-- 2.5 UI 工具 / 开屏动画 / 语言选择 / VIP 提升
-- ==========================================
current_tab = "home"

function dp(v)
    return math.floor(v * activity.getResources().getDisplayMetrics().density + 0.5)
end

function roundedBg(color_str, radius, stroke_str, stroke_w)
    local d = GradientDrawable()
    d.setShape(GradientDrawable.RECTANGLE)
    d.setColor(Color.parseColor(color_str))
    d.setCornerRadius(dp(radius) + 0.0)
    if stroke_str ~= nil then
        d.setStroke(dp(stroke_w or 1), Color.parseColor(stroke_str))
    end
    return d
end

function ovalBg(color_str, stroke_str, stroke_w)
    local d = GradientDrawable()
    d.setShape(GradientDrawable.OVAL)
    if color_str ~= nil then d.setColor(Color.parseColor(color_str)) end
    if stroke_str ~= nil then
        d.setStroke(dp(stroke_w or 2), Color.parseColor(stroke_str))
    end
    return d
end

-- 图片缺失时的占位图标，避免出现系统默认绿色圆点
function makeIconPlaceholder(label, size)
    local tv = TextView(activity)
    tv.setText(label)
    tv.setTextSize(math.max(12, math.floor(size / 3.4)))
    tv.setTypeface(nil, Typeface.BOLD)
    tv.setTextColor(Color.parseColor(color_bg))
    tv.setGravity(Gravity.CENTER)
    tv.setBackgroundDrawable(ovalBg(color_accent))
    return tv
end

-- ==========================================
-- 视觉组件：渐变、圆形裁切、图片铺满、入场动画
-- ==========================================
function gradientBitmap(rows, c_top, c_bottom)
    local bmp = Bitmap.createBitmap(4, rows, Bitmap.Config.ARGB_8888)
    pcall(function() bmp.eraseColor(Color.argb(0, 0, 0, 0)) end)
    local c = Canvas(bmp)
    local p = Paint()
    for i = 0, rows - 1 do
        local t = i / math.max(1, rows - 1)
        local a = math.floor(c_top[1] + (c_bottom[1] - c_top[1]) * t)
        local r = math.floor(c_top[2] + (c_bottom[2] - c_top[2]) * t)
        local g = math.floor(c_top[3] + (c_bottom[3] - c_top[3]) * t)
        local b = math.floor(c_top[4] + (c_bottom[4] - c_top[4]) * t)
        p.setColor(Color.argb(a, r, g, b))
        c.drawRect(0, i, 4, i + 1, p)
    end
    return bmp
end

function gradientView(c_top, c_bottom)
    local iv = ImageView(activity)
    iv.setImageBitmap(gradientBitmap(160, c_top, c_bottom))
    pcall(function() iv.setScaleType(ImageView.ScaleType.FIT_XY) end)
    return iv
end

function fillImage(iv, drawable)
    iv.setImageDrawable(drawable)
    pcall(function() iv.setScaleType(ImageView.ScaleType.CENTER_CROP) end)
end

function trackLetters(view, v)
    pcall(function() view.setLetterSpacing(v) end)
end

function makeCard(radius, color)
    local card = FrameLayout(activity)
    card.setBackgroundDrawable(roundedBg(color, radius, color_gold, 1))
    pcall(function() card.setClipToOutline(true) end)
    return card
end

function enterAnim(view, delay, dy, scale_from)
    view.setAlpha(0)
    view.setTranslationY(dp(dy or 26))
    if scale_from ~= nil then
        view.setScaleX(scale_from)
        view.setScaleY(scale_from)
    end
    view.animate().alpha(1).translationY(0).scaleX(1).scaleY(1)
        .setStartDelay(delay or 0).setDuration(430)
        .setInterpolator(DecelerateInterpolator(1.7)).start()
end

function pressable(view, on_click)
    view.onClick = function()
        view.animate().scaleX(0.965).scaleY(0.965).setDuration(85).start()
        Handler().postDelayed(Runnable({ run = function()
            view.animate().scaleX(1).scaleY(1).setDuration(190)
                .setInterpolator(OvershootInterpolator(1.5)).start()
            if on_click ~= nil then on_click() end
        end }), 90)
    end
end

-- ==========================================
-- 新年主题：全屏下雪 / 页面包装 / 新春横幅
-- ==========================================
math.randomseed(os.time())

snowHandler = nil

function stopSnow()
    if snowHandler ~= nil then
        pcall(function() snowHandler.removeCallbacksAndMessages(nil) end)
    end
    snowHandler = nil
end

function startSnow(layer)
    if not snowEnabled then return end
    local dm = activity.getResources().getDisplayMetrics()
    local W, H = dm.widthPixels, dm.heightPixels
    local flakes = {}
    local colors = { "#FFFFFFFF", "#FFFFF2CC", "#FFF4C95D", "#D9FFFFFF" }
    for i = 1, 64 do
        local tv = TextView(activity)
        if i % 4 == 0 then tv.setText("❅") else tv.setText("❄") end
        tv.setTextSize(8 + math.random(0, 13))
        tv.setTextColor(Color.parseColor(colors[math.random(1, #colors)]))
        tv.setAlpha(0.35 + math.random() * 0.55)
        tv.setRotation(math.random(0, 360))
        tv.setClickable(false)
        tv.setFocusable(false)
        tv.setFocusableInTouchMode(false)
        layer.addView(tv, FrameLayout.LayoutParams(-2, -2))

        local x = math.random(0, W)
        local y = math.random(0, H)
        tv.setX(x)
        tv.setY(y)
        flakes[#flakes + 1] = {
            tv = tv,
            x = x,
            y = y,
            vy = 1.2 + math.random() * 3.6,
            sway = 0.4 + math.random() * 1.4,
            phase = math.random() * 6.28,
            rot = math.random(0, 360),
            vr = -0.9 + math.random() * 1.8
        }
    end

    snowHandler = Handler()
    local tick
    tick = Runnable({ run = function()
        if snowHandler == nil then return end
        local dm2 = activity.getResources().getDisplayMetrics()
        local W2, H2 = dm2.widthPixels, dm2.heightPixels
        for i = 1, #flakes do
            local d = flakes[i]
            d.y = d.y + d.vy
            d.phase = d.phase + 0.045
            d.rot = d.rot + d.vr
            if d.y > H2 + 30 then
                d.y = -dp(30) - math.random(0, dp(140))
                d.x = math.random(0, W2)
            end
            d.tv.setX(d.x + math.sin(d.phase) * d.sway * 8)
            d.tv.setY(d.y)
            d.tv.setRotation(d.rot)
        end
        snowHandler.postDelayed(tick, 40)
    end })
    snowHandler.post(tick)
end

function setContentViewWithSnow(content)
    pcall(stopSnow)

    local wrapper = FrameLayout(activity)
    local bg = GradientDrawable()
    bg.setShape(GradientDrawable.RECTANGLE)
    bg.setOrientation(GradientDrawable.Orientation.TOP_BOTTOM)
    bg.setColors({ Color.parseColor("#6B0D16"), Color.parseColor("#240408") })
    wrapper.setBackgroundDrawable(bg)

    -- 右上角暖暖的金色光晕
    local glow = View(activity)
    local gd = GradientDrawable()
    gd.setShape(GradientDrawable.OVAL)
    gd.setGradientType(GradientDrawable.RADIAL_GRADIENT)
    gd.setColors({ Color.parseColor("#33F4C95D"), Color.parseColor("#00F4C95D") })
    gd.setGradientRadius(dp(280))
    glow.setBackgroundDrawable(gd)
    local glowLp = FrameLayout.LayoutParams(dp(560), dp(560))
    glowLp.gravity = Gravity.TOP | Gravity.RIGHT
    glowLp.setMargins(0, -dp(200), -dp(200), 0)
    wrapper.addView(glow, glowLp)

    -- 页面自身底色统一交给春联红渐变，避免各页颜色不一致
    pcall(function() content.setBackgroundColor(Color.TRANSPARENT) end)
    wrapper.addView(content, FrameLayout.LayoutParams(-1, -1))

    if snowEnabled then
        local snowLayer = FrameLayout(activity)
        snowLayer.setClickable(false)
        snowLayer.setFocusable(false)
        snowLayer.setFocusableInTouchMode(false)
        -- 雪层只是装饰，不能拦截触摸，否则下面的按钮点不到
        pcall(function()
            snowLayer.setOnTouchListener(function(v, ev)
                return false
            end)
        end)
        wrapper.addView(snowLayer, FrameLayout.LayoutParams(-1, -1))
        activity.setContentView(wrapper)
        applyFullScreen()
        startSnow(snowLayer)
    else
        activity.setContentView(wrapper)
        applyFullScreen()
    end
end

function styleInput(edit)
    edit.setBackgroundDrawable(roundedBg(color_card_inner, 12, color_border_soft, 1))
    edit.setGravity(Gravity.CENTER_VERTICAL)
    edit.setPadding(dp(14), dp(10), dp(14), dp(10))
    edit.setTextColor(Color.parseColor(color_text_main))
    edit.setHintTextColor(Color.parseColor(color_text_sub))
    return edit
end

-- 新春横幅：半透明玻璃底 + 金色细边 + 左右金色小点，比纯色红条更轻
function newYearBanner(text)
    local tv = TextView(activity)
    tv.setText(text or "2027 · 新春快乐 · 马到成功")
    tv.setTextColor(Color.parseColor(color_gold_soft))
    tv.setTextSize(11)
    tv.setTypeface(nil, Typeface.BOLD)
    tv.setGravity(Gravity.CENTER)
    tv.setPadding(dp(14), 0, dp(14), 0)
    local g = GradientDrawable()
    g.setShape(GradientDrawable.RECTANGLE)
    g.setOrientation(GradientDrawable.Orientation.LEFT_RIGHT)
    g.setColors({ Color.parseColor("#33D62828"), Color.parseColor("#1A2B060A") })
    g.setCornerRadius(dp(18))
    g.setStroke(dp(1), Color.parseColor("#99F4C95D"))
    tv.setBackgroundDrawable(g)
    return tv
end

SPLASH_STYLES = {
    { id = "classic", name = { zh = "经典淡入", en = "Classic Fade", ja = "クラシック" },
      desc = { zh = "淡入 + 弹性放大，干净利落", en = "Fade in with a springy scale", ja = "フェード＋弾むスケール" } },
    { id = "neon", name = { zh = "霓虹脉冲", en = "Neon Pulse", ja = "ネオン" },
      desc = { zh = "发光字闪烁，赛博夜色", en = "Glowing neon flicker", ja = "ネオンの点滅" } },
    { id = "particle", name = { zh = "粒子汇聚", en = "Particle Merge", ja = "パーティクル" },
      desc = { zh = "光点从四周汇聚成 Logo", en = "Light dots converge into the logo", ja = "光の粒がロゴに集まる" } },
    { id = "scan", name = { zh = "扫描光刃", en = "Scan Blade", ja = "スキャン" },
      desc = { zh = "一道光刃扫过屏幕", en = "A blade of light sweeps the screen", ja = "光の刃が画面を走る" } },
    { id = "ring", name = { zh = "光环扩散", en = "Ring Wave", ja = "リング" },
      desc = { zh = "声波光环层层扩散", en = "Ripples expand behind the logo", ja = "波紋が広がる" } },
}

function styleText(t)
    return t[lang] or t.zh
end

function currentSplashName()
    local id = sp.getString("splash_style", "classic")
    for _, st in ipairs(SPLASH_STYLES) do
        if st.id == id then return styleText(st.name) end
    end
    return styleText(SPLASH_STYLES[1].name)
end

-- VIP 激活弹窗：统一用深色圆角面板（与 App 红金风格一致，不再弹默认白色系统对话框）
function promptVipActivation(on_success)
    local dialog = AlertDialog.Builder(activity).create()
    local panel = LinearLayout(activity)
    panel.setOrientation(LinearLayout.VERTICAL)
    panel.setBackgroundDrawable(roundedBg(color_card, 22, color_gold, 1))
    panel.setPadding(dp(22), dp(20), dp(22), dp(14))

    local title = TextView(activity)
    title.setText(T("VIP 激活"))
    title.setTextColor(Color.parseColor(color_vip))
    title.setTextSize(19)
    title.setTypeface(nil, Typeface.BOLD)
    panel.addView(title)

    local desc = TextView(activity)
    desc.setText(T("请输入卡密 (如: HGSM)"))
    desc.setTextColor(Color.parseColor(color_text_sub))
    desc.setTextSize(12)
    desc.setPadding(0, dp(12), 0, dp(10))
    panel.addView(desc)

    local input = EditText(activity)
    styleInput(input)
    input.setHint(T("请输入卡密 (如: HGSM)"))
    input.setSingleLine(true)
    input.setLetterSpacing(0.08)
    panel.addView(input, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(52)))

    local row = LinearLayout(activity)
    row.setOrientation(LinearLayout.HORIZONTAL)
    row.setPadding(0, dp(18), 0, 0)
    panel.addView(row, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local cancel = TextView(activity)
    cancel.setText(T("取消"))
    cancel.setTextColor(Color.parseColor(color_text_sub))
    cancel.setTextSize(14)
    cancel.setGravity(Gravity.CENTER)
    cancel.setBackgroundDrawable(roundedBg(color_card_inner, 22, color_border_soft, 1))
    local lp_c = LinearLayout.LayoutParams(0, dp(46), 1)
    lp_c.setMargins(0, 0, dp(10), 0)
    row.addView(cancel, lp_c)

    local ok_btn = TextView(activity)
    ok_btn.setText(T("激活"))
    ok_btn.setTextColor(Color.parseColor(color_bg))
    ok_btn.setTextSize(14)
    ok_btn.setTypeface(nil, Typeface.BOLD)
    ok_btn.setGravity(Gravity.CENTER)
    ok_btn.setBackgroundDrawable(roundedBg(color_vip, 22))
    row.addView(ok_btn, LinearLayout.LayoutParams(0, dp(46), 1))

    cancel.onClick = function() dialog.dismiss() end
    ok_btn.onClick = function()
        local key = input.getText().toString()
        if key == nil or key == "" then
            showToast(T("请输入卡密"))
            return
        end
        showToast(T("正在验证…"))
        verifyKeyOnline(key, function(ok, days)
            if ok then
                setVip(days or 0)
                addKeyRecord(key, days or 0)
                dialog.dismiss()
                showToast(T("VIP 激活成功！"))
                if on_success ~= nil then on_success() end
            else
                showToast(T("卡密无效！"))
            end
        end)
    end

    dialog.setView(panel)
    pcall(function()
        local w = dialog.getWindow()
        w.setBackgroundDrawable(ColorDrawable(0))
        local lp = w.getAttributes()
        lp.width = math.floor(activity.getResources().getDisplayMetrics().widthPixels * 0.86)
        w.setAttributes(lp)
    end)
    dialog.show()
    pcall(function()
        -- show() 后 AppCompat 可能重设为圆角白底，再清一次保证面板自己的圆角生效
        local w = dialog.getWindow()
        w.setBackgroundDrawable(ColorDrawable(0))
    end)
end

-- ==========================================
-- 开屏动画：5 种 VIP 样式（classic 对所有用户开放）
-- ==========================================
function playSplash(style_id, on_done)
    local root = FrameLayout(activity)
    root.setBackgroundColor(Color.parseColor(color_bg))
    setContentViewWithSnow(root)

    local dm = activity.getResources().getDisplayMetrics()
    local sw, sh = dm.widthPixels, dm.heightPixels
    local h = Handler()
    local finished = false

    local wrap = LinearLayout(activity)
    wrap.setOrientation(LinearLayout.VERTICAL)
    wrap.setGravity(Gravity.CENTER)
    wrap.setAlpha(0)
    root.addView(wrap, FrameLayout.LayoutParams(-2, -2, Gravity.CENTER))

    local logo = TextView(activity)
    logo.setText("PL CLUB")
    logo.setTextColor(Color.parseColor(color_accent))
    logo.setTextSize(38)
    logo.setTypeface(nil, Typeface.BOLD)
    logo.setGravity(Gravity.CENTER)
    wrap.addView(logo)

    local tag = TextView(activity)
    tag.setText(T("专属电竞服务"))
    tag.setTextColor(Color.parseColor(color_text_sub))
    tag.setTextSize(11)
    tag.setGravity(Gravity.CENTER)
    tag.setPadding(0, dp(10), 0, 0)
    tag.setAlpha(0)
    wrap.addView(tag)

    local function finishSplash()
        if finished then return end
        finished = true
        pcall(function() root.animate().alpha(0).setDuration(260).start() end)
        h.postDelayed(Runnable({ run = function()
            if on_done ~= nil then
                local ok, err = pcall(on_done)
                if not ok then
                    showToast("启动失败: " .. tostring(err))
                end
            end
        end }), 300)
    end

    local function animClassic()
        wrap.setScaleX(0.86)
        wrap.setScaleY(0.86)
        wrap.animate().alpha(1).scaleX(1).scaleY(1).setDuration(900)
            .setInterpolator(OvershootInterpolator(1.1)).start()
        h.postDelayed(Runnable({ run = function()
            tag.animate().alpha(1).setDuration(460).start()
        end }), 430)
    end

    local function animNeon()
        pcall(function()
            logo.setShadowLayer(dp(18), 0, 0, Color.parseColor(color_accent))
        end)
        wrap.setScaleX(0.92)
        wrap.setScaleY(0.92)
        wrap.animate().alpha(1).scaleX(1).scaleY(1).setDuration(600).start()

        local glow = TextView(activity)
        glow.setText("PL CLUB")
        glow.setTextSize(38)
        glow.setTextColor(Color.parseColor(color_accent))
        glow.setTypeface(nil, Typeface.BOLD)
        glow.setGravity(Gravity.CENTER)
        glow.setAlpha(0.02)
        root.addView(glow, FrameLayout.LayoutParams(-2, -2, Gravity.CENTER))

        local n = 0
        local function blink()
            n = n + 1
            glow.animate().alpha((n % 2 == 0) and 0.02 or 0.55).setDuration(240).start()
            if n < 9 then
                h.postDelayed(Runnable({ run = blink }), 280)
            end
        end
        h.postDelayed(Runnable({ run = blink }), 380)
        h.postDelayed(Runnable({ run = function()
            tag.animate().alpha(1).setDuration(420).start()
        end }), 520)
    end

    local function animParticle()
        local rnd = Random()
        local cx, cy = sw / 2, sh / 2
        for i = 1, 36 do
            local dot = TextView(activity)
            dot.setBackgroundDrawable(ovalBg(color_accent))
            local size = dp(1 + rnd.nextInt(6))
            local lp = FrameLayout.LayoutParams(size, size)
            local px = rnd.nextInt(sw)
            local py = rnd.nextInt(sh)
            lp.leftMargin = px
            lp.topMargin = py
            dot.setAlpha(2)
            root.addView(dot, lp)
            local dx = cx - (px + size / 2)
            local dy = cy - (py + size / 2)
            dot.animate().translationX(dx).translationY(dy).alpha(0)
                .setDuration(540 + rnd.nextInt(340))
                .setStartDelay(rnd.nextInt(300))
                .setInterpolator(DecelerateInterpolator(1.4)).start()
        end
        h.postDelayed(Runnable({ run = function()
            wrap.setScaleX(2.08)
            wrap.setScaleY(2.08)
            wrap.animate().alpha(1).scaleX(1).scaleY(1).setDuration(520)
                .setInterpolator(OvershootInterpolator(1.4)).start()
            tag.animate().alpha(1).setDuration(400).start()
        end }), 760)
    end

    local function animScan()
        local bar = TextView(activity)
        bar.setBackgroundDrawable(roundedBg(color_accent, 2))
        bar.setAlpha(0.9)
        local lp = FrameLayout.LayoutParams(sw - dp(40), dp(5))
        lp.leftMargin = dp(20)
        lp.topMargin = dp(20)
        root.addView(bar, lp)
        bar.animate().translationY(sh - dp(40)).setDuration(980)
            .setInterpolator(DecelerateInterpolator(1.1)).start()

        h.postDelayed(Runnable({ run = function()
            bar.animate().alpha(0).setDuration(240).start()
            wrap.setScaleX(0.9)
            wrap.setScaleY(0.9)
            wrap.animate().alpha(1).scaleX(1).scaleY(1).setDuration(560)
                .setInterpolator(OvershootInterpolator(1.2)).start()
            tag.animate().alpha(1).setDuration(420).start()
        end }), 540)
    end

    local function animRing()
        for i = 1, 3 do
            local ring = TextView(activity)
            ring.setBackgroundDrawable(ovalBg(nil, color_accent, 5))
            local size = dp(170)
            local lp = FrameLayout.LayoutParams(size, size, Gravity.CENTER)
            root.addView(ring, lp)
            ring.setAlpha(0.0)
            ring.setScaleX(0.25)
            ring.setScaleY(0.25)
            local delay = 220 * (i - 1)
            h.postDelayed(Runnable({ run = function()
                ring.setAlpha(0.6)
                ring.animate().scaleX(2.7).scaleY(2.7).setDuration(1250)
                    .setInterpolator(DecelerateInterpolator(1.2)).start()
                h.postDelayed(Runnable({ run = function()
                    ring.animate().alpha(0).setDuration(280).start()
                end }), 1050)
            end }), delay)
        end
        h.postDelayed(Runnable({ run = function()
            wrap.setScaleX(0.88)
            wrap.setScaleY(0.88)
            wrap.animate().alpha(1).scaleX(1).scaleY(1).setDuration(600)
                .setInterpolator(OvershootInterpolator(1.3)).start()
            h.postDelayed(Runnable({ run = function()
                tag.animate().alpha(1).setDuration(380).start()
            end }), 300)
        end }), 420)
    end

    local function startAnim()
        if style_id == "neon" then animNeon()
        elseif style_id == "particle" then animParticle()
        elseif style_id == "scan" then animScan()
        elseif style_id == "ring" then animRing()
        else animClassic() end
    end

    h.postDelayed(Runnable({ run = function() pcall(startAnim) end }), 80)
    h.postDelayed(Runnable({ run = finishSplash }), 2150)
end

-- ==========================================
-- 开屏动画选择器（VIP 提升按钮）
-- ==========================================
function showSplashPicker()
    if not isVipValid() then
        AlertDialog.Builder(activity)
            .setTitle(T("VIP 专属开屏动画"))
            .setMessage(T("开通 VIP 解锁 5 款酷炫开屏动画"))
            .setPositiveButton(T("去激活"), {
                onClick = function()
                    promptVipActivation(function() showSplashPicker() end)
                end
            })
            .setNegativeButton(T("取消"), nil)
            .show()
        return
    end

    local box = LinearLayout(activity)
    box.setOrientation(LinearLayout.VERTICAL)
    box.setBackgroundColor(Color.parseColor(color_bg))
    box.setPadding(dp(22), dp(24), dp(22), dp(16))

    local tv_title = TextView(activity)
    tv_title.setText(T("选择开屏动画"))
    tv_title.setTextColor(Color.parseColor(color_accent))
    tv_title.setTextSize(19)
    tv_title.setTypeface(nil, Typeface.BOLD)
    box.addView(tv_title)

    local tv_sub = TextView(activity)
    tv_sub.setText(T("点击卡片立即预览"))
    tv_sub.setTextColor(Color.parseColor(color_text_sub))
    tv_sub.setTextSize(11)
    tv_sub.setPadding(0, dp(4), 0, dp(16))
    box.addView(tv_sub)

    local dialog = nil
    local current_style = sp.getString("splash_style", "classic")

    for _, st in ipairs(SPLASH_STYLES) do
        local row = LinearLayout(activity)
        row.setOrientation(LinearLayout.HORIZONTAL)
        row.setGravity(Gravity.CENTER_VERTICAL)
        row.setPadding(dp(16), dp(14), dp(16), dp(14))
        local on = (st.id == current_style)
        row.setBackgroundDrawable(roundedBg(color_card, 16, on and color_accent or color_border_soft, 2))
        local lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp.setMargins(0, 0, 0, dp(10))
        box.addView(row, lp)

        local dot = TextView(activity)
        dot.setBackgroundDrawable(ovalBg(color_accent))
        local lp_dot = LinearLayout.LayoutParams(dp(9), dp(9))
        lp_dot.setMargins(0, 0, dp(14), 0)
        row.addView(dot, lp_dot)

        local col = LinearLayout(activity)
        col.setOrientation(LinearLayout.VERTICAL)
        local name = TextView(activity)
        name.setText(styleText(st.name))
        name.setTextColor(Color.parseColor(color_text_main))
        name.setTextSize(15)
        name.setTypeface(nil, Typeface.BOLD)
        col.addView(name)
        local desc = TextView(activity)
        desc.setText(styleText(st.desc))
        desc.setTextColor(Color.parseColor(color_text_sub))
        desc.setTextSize(10)
        desc.setPadding(0, dp(2), 0, 0)
        col.addView(desc)
        row.addView(col, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))

        local badge = TextView(activity)
        badge.setText(on and T("当前使用") or T("预览"))
        badge.setTextColor(Color.parseColor(on and color_accent or color_text_sub))
        badge.setTextSize(11)
        row.addView(badge)

        row.onClick = function()
            sp.edit().putString("splash_style", st.id).commit()
            if dialog ~= nil then dialog.dismiss() end
            playSplash(st.id, function() loadMainUI(current_tab) end)
        end
    end

    local btn_cancel = Button(activity)
    btn_cancel.setText(T("取消"))
    btn_cancel.setTextColor(Color.WHITE)
    btn_cancel.setBackgroundColor(Color.parseColor(color_button_dark))
    box.addView(btn_cancel, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(46)))

    local scrollBox = ScrollView(activity)
    scrollBox.addView(box)

    dialog = AlertDialog.Builder(activity, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        .setView(scrollBox).create()
    dialog.getWindow().setBackgroundDrawable(ColorDrawable(0x00000000))
    btn_cancel.onClick = function() dialog.dismiss() end
    dialog.show()
end

-- ==========================================
-- 底部导航图标（Canvas 绘制，不依赖图片资源）
-- name: home / order / chat / vip / mine
function makeNavIconBitmap(name, size, color_str)
    size = size or 72
    local bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
    local c = Canvas(bmp)
    local paint = Paint()
    paint.setAntiAlias(true)
    paint.setStyle(Paint.Style.STROKE)
    pcall(function() paint.setStrokeCap(Paint.Cap.ROUND) end)
    pcall(function() paint.setStrokeJoin(Paint.Join.ROUND) end)
    paint.setStrokeWidth(math.max(3, size * 0.07))
    paint.setColor(Color.parseColor(color_str))
    local s = size / 100

    local function newPath()
        local p = Path()
        return p
    end

    if name == "home" then
        local roof = newPath()
        roof.moveTo(15 * s, 52 * s)
        roof.lineTo(50 * s, 19 * s)
        roof.lineTo(85 * s, 52 * s)
        c.drawPath(roof, paint)
        local body = newPath()
        body.moveTo(26 * s, 48 * s)
        body.lineTo(26 * s, 83 * s)
        body.lineTo(74 * s, 83 * s)
        body.lineTo(74 * s, 48 * s)
        c.drawPath(body, paint)
        local door = newPath()
        door.moveTo(43 * s, 83 * s)
        door.lineTo(43 * s, 63 * s)
        door.lineTo(57 * s, 63 * s)
        door.lineTo(57 * s, 83 * s)
        c.drawPath(door, paint)
    elseif name == "order" then
        local p = newPath()
        p.moveTo(27 * s, 16 * s)
        p.lineTo(73 * s, 16 * s)
        p.lineTo(73 * s, 86 * s)
        p.lineTo(50 * s, 69 * s)
        p.lineTo(27 * s, 86 * s)
        p.close()
        c.drawPath(p, paint)
    elseif name == "chat" then
        c.drawRoundRect(RectF(15 * s, 20 * s, 85 * s, 68 * s), 18 * s, 18 * s, paint)
        local tail = newPath()
        tail.moveTo(33 * s, 68 * s)
        tail.lineTo(34 * s, 84 * s)
        tail.lineTo(52 * s, 68 * s)
        c.drawPath(tail, paint)
        c.drawCircle(38 * s, 44 * s, 2.2 * s, solidPaint(paint))
        c.drawCircle(50 * s, 44 * s, 2.2 * s, solidPaint(paint))
        c.drawCircle(62 * s, 44 * s, 2.2 * s, solidPaint(paint))
    elseif name == "vip" then
        local p = newPath()
        p.moveTo(17 * s, 80 * s)
        p.lineTo(25 * s, 38 * s)
        p.lineTo(39 * s, 57 * s)
        p.lineTo(50 * s, 26 * s)
        p.lineTo(61 * s, 57 * s)
        p.lineTo(75 * s, 38 * s)
        p.lineTo(83 * s, 80 * s)
        p.close()
        c.drawPath(p, paint)
        c.drawLine(17 * s, 80 * s, 83 * s, 80 * s, paint)
    elseif name == "mine" then
        c.drawCircle(50 * s, 33 * s, 16 * s, paint)
        local p = newPath()
        p.moveTo(19 * s, 87 * s)
        p.cubicTo(19 * s, 66 * s, 33 * s, 58 * s, 50 * s, 58 * s)
        p.cubicTo(67 * s, 58 * s, 81 * s, 66 * s, 81 * s, 87 * s)
        c.drawPath(p, paint)
    end
    return bmp
end

-- 图标里的小圆点用实心笔刷
function solidPaint(stroke_paint)
    local p = Paint()
    p.setAntiAlias(true)
    p.setStyle(Paint.Style.FILL)
    p.setColor(stroke_paint.getColor())
    return p
end

-- 磨砂玻璃胶囊背景
function makeGlassPill(radius, stroke_w)
    local g = GradientDrawable()
    g.setShape(GradientDrawable.RECTANGLE)
    g.setCornerRadius(radius)
    g.setOrientation(GradientDrawable.Orientation.TOP_BOTTOM)
    g.setColors({ Color.parseColor("#55FFFFFF"), Color.parseColor("#1AFFFFFF") })
    g.setStroke(stroke_w or 1, Color.parseColor("#8CFFFFFF"))
    return g
end

-- 语言选择界面（首次启动 / 设置里可再进）
-- ==========================================
LANG_OPTIONS = {
    { code = "en", badge = "EN", title = "English", sub = "English (US)" },
    { code = "zh", badge = "中", title = "中文", sub = "简体中文" },
    { code = "ja", badge = "日", title = "日本語", sub = "日本語 (JP)" },
}

-- 用 Canvas 画一个线框地球，避免依赖图片/表情字体
function makeGlobeBitmap(size, color_str)
    local bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
    local c = Canvas(bmp)
    local paint = Paint()
    paint.setAntiAlias(true)
    paint.setStyle(Paint.Style.STROKE)
    paint.setStrokeWidth(math.max(2, math.floor(size * 0.018)))
    paint.setColor(Color.parseColor(color_str))

    local cx, cy = size / 2, size / 2
    local r = size * 0.36

    c.drawCircle(cx, cy, r, paint)

    -- 经线
    for i = 1, 4 do
        local w = math.abs(math.cos(i * math.pi / 5)) * r
        if w < r * 0.2 then w = r * 0.2 end
        local rect = RectF(cx - w, cy - r, cx + w, cy + r)
        c.drawOval(rect, paint)
    end

    -- 纬线
    for i = -2, 2 do
        local yy = i * r / 3
        local rr = math.sqrt(math.max(r * r - yy * yy, 0))
        c.drawLine(cx - rr, cy + yy, cx + rr, cy + yy, paint)
    end

    -- 赤道加粗一点，增加球体感
    paint.setStrokeWidth(math.max(3, math.floor(size * 0.024)))
    c.drawLine(cx - r, cy, cx + r, cy, paint)

    return bmp
end

function showLanguageScreen(on_done)
    local root = FrameLayout(activity)
    root.setBackgroundColor(Color.parseColor(color_bg))
    setContentViewWithSnow(root)

    local h = Handler()
    local selected = lang
    local busy = false
    local alive = true
    local cards = {}

    -- ---------- 背景光斑 ----------
    local blob1 = TextView(activity)
    blob1.setBackgroundDrawable(ovalBg("#33F4C95D"))
    local lp_b1 = FrameLayout.LayoutParams(dp(430), dp(430))
    lp_b1.leftMargin = -dp(160)
    lp_b1.topMargin = -dp(120)
    root.addView(blob1, lp_b1)

    local blob2 = TextView(activity)
    blob2.setBackgroundDrawable(ovalBg("#1AD62828"))
    local lp_b2 = FrameLayout.LayoutParams(dp(520), dp(520))
    lp_b2.leftMargin = dp(150)
    lp_b2.topMargin = dp(420)
    root.addView(blob2, lp_b2)

    local function drift(view, dx, dy, ms)
        if view == nil then return end
        view.animate().translationX(dx).translationY(dy).setDuration(ms)
            .setInterpolator(LinearInterpolator()).start()
    end

    local function driftLoop()
        if not alive then return end
        drift(blob1, dp(26), dp(18), 4000)
        drift(blob2, -dp(30), -dp(22), 4200)
        h.postDelayed(Runnable({ run = function()
            if not alive then return end
            drift(blob1, 0, 0, 4200)
            drift(blob2, 0, 0, 4000)
            h.postDelayed(Runnable({ run = driftLoop }), 4300)
        end }), 4100)
    end

    -- ---------- 主内容 ----------
    local content = LinearLayout(activity)
    content.setOrientation(LinearLayout.VERTICAL)
    content.setGravity(Gravity.CENTER)
    content.setPadding(dp(28), 0, dp(28), 0)
    root.addView(content, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    local header = LinearLayout(activity)
    header.setOrientation(LinearLayout.VERTICAL)
    header.setGravity(Gravity.CENTER)
    content.addView(header, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    -- 地球区域
    local globe_box = FrameLayout(activity)
    globe_box.setAlpha(0)
    globe_box.setScaleX(0.3)
    globe_box.setScaleY(0.3)
    globe_box.setClipChildren(false)
    globe_box.setClipToPadding(false)
    header.setClipChildren(false)
    content.setClipChildren(false)
    header.addView(globe_box, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(150)))

    local halo = TextView(activity)
    halo.setBackgroundDrawable(ovalBg("#33F4C95D"))
    globe_box.addView(halo, FrameLayout.LayoutParams(dp(120), dp(120), Gravity.CENTER))

    local orbit = TextView(activity)
    orbit.setBackgroundDrawable(ovalBg(nil, "#66F4C95D", 1))
    orbit.setAlpha(0)
    globe_box.addView(orbit, FrameLayout.LayoutParams(dp(158), dp(96), Gravity.CENTER))

    local globe_iv = nil
    local ok_globe, bitmap = pcall(makeGlobeBitmap, dp(112), color_accent)
    if ok_globe and bitmap ~= nil then
        globe_iv = ImageView(activity)
        globe_iv.setImageBitmap(bitmap)
        globe_box.addView(globe_iv, FrameLayout.LayoutParams(dp(112), dp(112), Gravity.CENTER))
    else
        local fallback = TextView(activity)
        fallback.setText("◎")
        fallback.setTextSize(46)
        fallback.setGravity(Gravity.CENTER)
        fallback.setTextColor(Color.parseColor(color_accent))
        globe_box.addView(fallback, FrameLayout.LayoutParams(dp(112), dp(112), Gravity.CENTER))
        globe_iv = fallback
    end

    local function spinGlobe()
        if not alive then return end
        globe_iv.animate().rotationBy(360).setDuration(4200)
            .setInterpolator(LinearInterpolator()).start()
        h.postDelayed(Runnable({ run = spinGlobe }), 4200)
    end

    local function spinOrbit()
        if not alive then return end
        orbit.animate().rotationBy(-360).setDuration(9000)
            .setInterpolator(LinearInterpolator()).start()
        h.postDelayed(Runnable({ run = spinOrbit }), 9000)
    end

    -- 光环扩散
    local function ripple(count)
        if not alive then return end
        for i = 1, count do
            local ring = TextView(activity)
            ring.setBackgroundDrawable(ovalBg(nil, "#66F4C95D", 2))
            ring.setAlpha(0)
            ring.setScaleX(0.55)
            ring.setScaleY(0.55)
            globe_box.addView(ring, FrameLayout.LayoutParams(dp(120), dp(120), Gravity.CENTER))
            local delay = (i - 1) * 320
            h.postDelayed(Runnable({ run = function()
                if not alive then return end
                ring.animate().alpha(0.75).scaleX(1.9).scaleY(1.9).setDuration(1300)
                    .setInterpolator(DecelerateInterpolator(1.4)).start()
                h.postDelayed(Runnable({ run = function()
                    ring.animate().alpha(0).setDuration(320).start()
                end }), 900)
            end }), delay)
        end
    end

    -- 标题
    local title = TextView(activity)
    title.setText(T("选择语言"))
    title.setTextColor(Color.parseColor(color_text_main))
    title.setTextSize(26)
    title.setTypeface(nil, Typeface.BOLD)
    title.setGravity(Gravity.CENTER)
    title.setAlpha(0)
    title.setTranslationY(dp(22))
    title.setPadding(0, dp(8), 0, dp(6))
    header.addView(title)

    local sub = TextView(activity)
    sub.setText(T("随时可以在设置里更改"))
    sub.setTextColor(Color.parseColor(color_text_sub))
    sub.setTextSize(12)
    sub.setGravity(Gravity.CENTER)
    sub.setAlpha(0)
    sub.setTranslationY(dp(14))
    sub.setPadding(0, 0, 0, dp(14))
    header.addView(sub)

    local divider = TextView(activity)
    divider.setBackgroundDrawable(roundedBg(color_accent, 2))
    divider.setAlpha(0)
    divider.setScaleX(0.15)
    local lp_div = LinearLayout.LayoutParams(dp(46), dp(3))
    lp_div.setMargins(0, 0, 0, dp(14))
    header.addView(divider, lp_div)

    local function applyCard(i, animate)
        local item = cards[i]
        local on = (item.code == selected)
        item.row.setBackgroundDrawable(roundedBg(color_card, 18, on and color_accent or color_border_soft, on and 2 or 1))
        item.check.animate().alpha(on and 1 or 0).setDuration(animate and 200 or 0).start()
        item.title.setTextColor(Color.parseColor(on and color_accent or color_text_main))
    end

    for i, opt in ipairs(LANG_OPTIONS) do
        local row = LinearLayout(activity)
        row.setOrientation(LinearLayout.HORIZONTAL)
        row.setGravity(Gravity.CENTER_VERTICAL)
        row.setPadding(dp(20), dp(18), dp(20), dp(18))
        row.setAlpha(0)
        row.setTranslationY(dp(64))
        row.setScaleX(0.96)
        row.setScaleY(0.96)
        local lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp.setMargins(0, dp(7), 0, dp(7))
        content.addView(row, lp)

        local badge = TextView(activity)
        badge.setText(opt.badge)
        badge.setTextSize(14)
        badge.setTypeface(nil, Typeface.BOLD)
        badge.setTextColor(Color.parseColor(color_bg))
        badge.setGravity(Gravity.CENTER)
        badge.setBackgroundDrawable(ovalBg(color_accent))
        row.addView(badge, LinearLayout.LayoutParams(dp(44), dp(44)))

        local col = LinearLayout(activity)
        col.setOrientation(LinearLayout.VERTICAL)
        col.setPadding(dp(16), 0, dp(8), 0)
        local tt = TextView(activity)
        tt.setText(opt.title)
        tt.setTextColor(Color.parseColor(opt.code == selected and color_accent or color_text_main))
        tt.setTextSize(17)
        tt.setTypeface(nil, Typeface.BOLD)
        col.addView(tt)
        local ss = TextView(activity)
        ss.setText(opt.sub)
        ss.setTextColor(Color.parseColor(color_text_sub))
        ss.setTextSize(11)
        ss.setPadding(0, dp(3), 0, 0)
        col.addView(ss)
        row.addView(col, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))

        local check = TextView(activity)
        check.setText("✓")
        check.setTextSize(19)
        check.setTextColor(Color.parseColor(color_accent))
        check.setAlpha(0)
        row.addView(check, LinearLayout.LayoutParams(dp(26), LinearLayout.LayoutParams.WRAP_CONTENT))

        cards[i] = { row = row, check = check, code = opt.code, title = tt }
        applyCard(i, false)

        row.onClick = function()
            if busy then return end
            busy = true
            selected = opt.code
            for j = 1, #cards do applyCard(j, true) end

            row.animate().scaleX(1.04).scaleY(1.04).setDuration(130).start()
            h.postDelayed(Runnable({ run = function()
                row.animate().scaleX(1).scaleY(1).setDuration(180).start()
            end }), 140)

            lang = opt.code
            sp.edit().putString("lang", lang).putBoolean("lang_chosen", true).commit()
            showToast(T("语言已切换"))

            h.postDelayed(Runnable({ run = function()
                alive = false
                root.animate().alpha(0).setDuration(280).start()
                h.postDelayed(Runnable({ run = function()
                    if on_done ~= nil then
                        local ok, err = pcall(on_done)
                        if not ok then
                            showToast("启动失败: " .. tostring(err))
                        end
                    end
                end }), 320)
            end }), 420)
        end
    end

    -- 底部水印
    local watermark = TextView(activity)
    watermark.setText("PL CLUB · v4.6.19")
    watermark.setTextColor(Color.parseColor("#55FFFFFF"))
    watermark.setTextSize(10)
    watermark.setAlpha(0)
    root.addView(watermark, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT,
        Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL))

    -- ---------- 入场时间轴（约 3.4 秒） ----------
    driftLoop()

    h.postDelayed(Runnable({ run = function()
        if not alive then return end
        globe_box.animate().alpha(1).scaleX(1).scaleY(1).setDuration(820)
            .setInterpolator(OvershootInterpolator(1.2)).start()
        orbit.animate().alpha(1).setDuration(700).start()
        spinGlobe()
        spinOrbit()
        ripple(3)
    end }), 80)

    h.postDelayed(Runnable({ run = function()
        if not alive then return end
        title.animate().alpha(1).translationY(0).setDuration(620)
            .setInterpolator(DecelerateInterpolator(1.8)).start()
    end }), 700)

    h.postDelayed(Runnable({ run = function()
        if not alive then return end
        sub.animate().alpha(1).translationY(0).setDuration(520).start()
    end }), 900)

    h.postDelayed(Runnable({ run = function()
        if not alive then return end
        divider.animate().alpha(1).scaleX(1).setDuration(520)
            .setInterpolator(DecelerateInterpolator(1.6)).start()
    end }), 1020)

    for i, item in ipairs(cards) do
        h.postDelayed(Runnable({ run = function()
            if not alive then return end
            item.row.animate().alpha(1).translationY(0).scaleX(1).scaleY(1)
                .setDuration(640)
                .setInterpolator(OvershootInterpolator(1.08)).start()
        end }), 1180 + (i - 1) * 330)
    end

    h.postDelayed(Runnable({ run = function()
        if not alive then return end
        watermark.animate().alpha(1).setDuration(900).start()
    end }), 2600)
end

mediaPlayer = nil
introPlayer = nil

-- ==========================================
-- 进场音乐（每次进入软件播放一遍）
-- ==========================================
function stopIntroMusic()
    pcall(function()
        if introPlayer ~= nil then
            if introPlayer.isPlaying() then introPlayer.stop() end
            introPlayer.release()
        end
    end)
    introPlayer = nil
end

function playIntroMusic()
    stopIntroMusic()
    local path = findImagePath("intro.mp3")
    if path == nil then return end
    local ok = pcall(function()
        introPlayer = MediaPlayer()
        introPlayer.setAudioStreamType(AudioManager.STREAM_MUSIC)
        introPlayer.setDataSource(path)
        introPlayer.setLooping(false)
        introPlayer.prepare()
        introPlayer.start()
    end)
    if not ok then
        stopIntroMusic()
    end
end

-- ==========================================
-- 3. VIP 专属恶搞特效 (加入音频读取)
-- ==========================================
floatView = nil
windowManager = nil
floatParams = nil
floatHandler = nil
floatRunnable = nil
closeBtnView = nil
closeParams = nil
trollView = nil
trollParams = nil
trollHandler = nil
trollRunnable = nil

function createVipTrollEffect()
    if floatView ~= nil then return end
    if not isVipValid() then
        showToast(T("开通 VIP 解锁 5 款酷炫开屏动画"))
        return
    end
    pcall(stopIntroMusic)
    
    if Build.VERSION.SDK_INT >= 23 and not Settings.canDrawOverlays(activity) then
        showToast(T("请先授予悬浮窗权限！"))
        local intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:" .. activity.getPackageName()))
        activity.startActivity(intent)
        return
    end

    -- 播放音乐（按项目目录查找，换手机或改项目名也能找到）
    pcall(function()
        if mediaPlayer == nil then
            local audioPath = findImagePath("n.mp3") or findImagePath("x.mp3")
            if audioPath == nil then return end

            local audioManager = activity.getSystemService(Context.AUDIO_SERVICE)
            local maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, maxVolume, 0)

            mediaPlayer = MediaPlayer()
            mediaPlayer.setDataSource(audioPath)
            mediaPlayer.prepare()
            mediaPlayer.setLooping(true)
            mediaPlayer.start()
        end
    end)

    windowManager = activity.getSystemService(activity.WINDOW_SERVICE)
    
    local rootLayout = FrameLayout(activity)
    local scrollContainer = FrameLayout(activity)
    local fallingItems = {}
    local fallingParams = {}
    local random = Random()
    local text_str = "huangzu666"

    local imageDrawable = loadLocalImage("x")

    for i = 1, 50 do
        if i % 2 == 0 and imageDrawable ~= nil then
            local img = ImageView(activity)
            img.setImageDrawable(imageDrawable)
            local size = 30 + random.nextInt(30)
            local lp = FrameLayout.LayoutParams(size, size)
            lp.leftMargin = random.nextInt(900) - 100 
            lp.topMargin = -random.nextInt(1200) 
            img.setAlpha(0.5 + random.nextFloat() * 0.5)
            
            scrollContainer.addView(img, lp)
            table.insert(fallingItems, img)
            table.insert(fallingParams, {lp = lp, isImg = true})
        else
            local tv = TextView(activity)
            tv.setText(text_str)
            tv.setTextSize(12 + random.nextInt(18))
            tv.setTextColor(Color.parseColor(color_vip))
            tv.setTypeface(nil, Typeface.BOLD)
            tv.setAlpha(0.2 + random.nextFloat() * 0.8)
            
            local lp = FrameLayout.LayoutParams(-2, -2)
            lp.leftMargin = random.nextInt(900) - 100 
            lp.topMargin = -random.nextInt(1200) 
            
            scrollContainer.addView(tv, lp)
            table.insert(fallingItems, tv)
            table.insert(fallingParams, {lp = lp, isImg = false})
        end
    end
    
    rootLayout.addView(scrollContainer, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    floatParams = WindowManager.LayoutParams()
    floatParams.width = WindowManager.LayoutParams.MATCH_PARENT
    floatParams.height = WindowManager.LayoutParams.MATCH_PARENT
    floatParams.format = PixelFormat.TRANSLUCENT
    floatParams.type = Build.VERSION.SDK_INT >= 26 and WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY or WindowManager.LayoutParams.TYPE_PHONE
    floatParams.flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
    floatParams.gravity = Gravity.TOP | Gravity.LEFT

    floatView = rootLayout
    windowManager.addView(floatView, floatParams)

    floatHandler = Handler()
    floatRunnable = Runnable({
        run = function()
            if floatView == nil then return end
            local screenHeight = activity.getResources().getDisplayMetrics().heightPixels
            for i = 1, #fallingItems do
                local data = fallingParams[i]
                local lp = data.lp
                if data.isImg then
                    lp.topMargin = lp.topMargin + 4
                    lp.leftMargin = lp.leftMargin + (random.nextInt(5) - 2)
                else
                    lp.topMargin = lp.topMargin + 3
                end
                if lp.topMargin > screenHeight then lp.topMargin = -100 end
                fallingItems[i].setLayoutParams(lp)
            end
            floatHandler.postDelayed(floatRunnable, 30)
        end
    })
    floatHandler.postDelayed(floatRunnable, 30)

    trollView = LinearLayout(activity)
    trollView.setOrientation(LinearLayout.VERTICAL)
    trollView.setGravity(Gravity.CENTER)
    trollView.setBackgroundColor(Color.parseColor("#80000000")) 

    local trollText = TextView(activity)
    trollText.setText(T("警告：数据删除中...\n请勿关闭手机！"))
    trollText.setTextColor(Color.RED)
    trollText.setTextSize(30)
    trollText.setTypeface(nil, Typeface.BOLD)
    trollText.setGravity(Gravity.CENTER)
    trollView.addView(trollText)

    trollParams = WindowManager.LayoutParams()
    trollParams.width = 800
    trollParams.height = 400
    trollParams.format = PixelFormat.TRANSLUCENT
    trollParams.type = Build.VERSION.SDK_INT >= 26 and WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY or WindowManager.LayoutParams.TYPE_PHONE
    trollParams.flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN 
    trollParams.gravity = Gravity.CENTER
    
    windowManager.addView(trollView, trollParams)

    trollHandler = Handler()
    trollRunnable = Runnable({
        run = function()
            if trollView == nil then return end
            trollParams.x = random.nextInt(40) - 20
            trollParams.y = random.nextInt(40) - 20
            windowManager.updateViewLayout(trollView, trollParams)
            trollHandler.postDelayed(trollRunnable, 100)
        end
    })
    trollHandler.postDelayed(trollRunnable, 100)

    closeBtnView = Button(activity)
    closeBtnView.setText(T("强行关闭"))
    closeBtnView.setTextColor(Color.WHITE)
    closeBtnView.setBackgroundColor(Color.parseColor("#D32F2F"))
    closeBtnView.setTextSize(14)

    closeParams = WindowManager.LayoutParams()
    closeParams.width = 250
    closeParams.height = 120
    closeParams.format = PixelFormat.TRANSLUCENT
    closeParams.type = Build.VERSION.SDK_INT >= 26 and WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY or WindowManager.LayoutParams.TYPE_PHONE
    closeParams.flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
    closeParams.gravity = Gravity.TOP | Gravity.RIGHT
    closeParams.x = 30
    closeParams.y = 100

    windowManager.addView(closeBtnView, closeParams)

    closeBtnView.onClick = function()
        if floatView ~= nil then
            if floatHandler then floatHandler.removeCallbacks(floatRunnable) end
            windowManager.removeView(floatView)
            floatView = nil
        end
        if trollView ~= nil then
            if trollHandler then trollHandler.removeCallbacks(trollRunnable) end
            windowManager.removeView(trollView)
            trollView = nil
        end
        if closeBtnView ~= nil then
            windowManager.removeView(closeBtnView)
            closeBtnView = nil
        end
        if mediaPlayer ~= nil then
            mediaPlayer.stop()
            mediaPlayer.release()
            mediaPlayer = nil
        end
        showToast(T("已强行终止进程"))
    end
end

-- ==========================================
-- 4. 支付弹窗界面
-- ==========================================
function showPayDialog(title_text, price_text)
    local dialog_layout = LinearLayout(activity)
    dialog_layout.setOrientation(LinearLayout.VERTICAL)
    dialog_layout.setBackgroundColor(Color.parseColor(color_bg))
    dialog_layout.setPadding(60, 60, 60, 60)
    dialog_layout.setGravity(Gravity.CENTER)

    local pay_drawable = loadLocalImage("zf")
    if pay_drawable ~= nil then
        local img = ImageView(activity)
        img.setImageDrawable(pay_drawable)
        dialog_layout.addView(img, LinearLayout.LayoutParams(300, 300))
    else
        local qr_ph = TextView(activity)
        qr_ph.setText("QR")
        qr_ph.setTextSize(42)
        qr_ph.setTypeface(nil, Typeface.BOLD)
        qr_ph.setTextColor(Color.parseColor(color_accent))
        qr_ph.setGravity(Gravity.CENTER)
        qr_ph.setBackgroundDrawable(roundedBg("#33C81D25", 16, color_accent, 2))
        dialog_layout.addView(qr_ph, LinearLayout.LayoutParams(300, 300))
    end

    local tv_title = TextView(activity)
    tv_title.setText(title_text)
    tv_title.setTextColor(Color.parseColor(color_text_main))
    tv_title.setTextSize(20)
    tv_title.setTypeface(nil, Typeface.BOLD)
    tv_title.setPadding(0, 20, 0, 10)
    dialog_layout.addView(tv_title)

    local tv_price = TextView(activity)
    tv_price.setText(T("需支付：") .. price_text)
    tv_price.setTextColor(Color.parseColor(color_accent))
    tv_price.setTextSize(18)
    tv_price.setPadding(0, 0, 0, 20)
    dialog_layout.addView(tv_price)

    local contact_input = EditText(activity)
    contact_input.setHint(T("联系方式（微信/QQ/手机号）"))
    contact_input.setText(sp.getString("contact", ""))
    contact_input.setTextColor(Color.parseColor(color_text_main))
    contact_input.setSingleLine(true)
    local lp_contact = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 110)
    lp_contact.setMargins(0, 0, 0, 20)
    dialog_layout.addView(contact_input, lp_contact)

    local btn_goto_wechat = Button(activity)
    btn_goto_wechat.setText(T("保存二维码并打开微信"))
    btn_goto_wechat.setTextColor(Color.WHITE)
    btn_goto_wechat.setTextSize(16)
    btn_goto_wechat.setBackgroundColor(Color.parseColor(color_wechat))
    dialog_layout.addView(btn_goto_wechat, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120))

    local btn_confirm = Button(activity)
    btn_confirm.setText(T("未支付"))
    btn_confirm.setTextColor(Color.WHITE)
    btn_confirm.setTextSize(16)
    btn_confirm.setBackgroundColor(Color.parseColor(color_button_dark))
    btn_confirm.setEnabled(false)
    local lp_btn2 = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120)
    lp_btn2.setMargins(0, 20, 0, 0)
    dialog_layout.addView(btn_confirm, lp_btn2)

    local dialog = AlertDialog.Builder(activity).setView(dialog_layout).create()
    local order_saved = false

    btn_goto_wechat.onClick = function()
        local bitmap = DrawableToBitmap(loadLocalImage("zf"))
        if bitmap then
            MediaStore.Images.Media.insertImage(activity.getContentResolver(), bitmap, "PLClub_PayQR", T("支付二维码"))
            showToast(T("二维码已保存到相册"))
        end
        btn_confirm.setText(T("我已完成支付"))
        btn_confirm.setBackgroundColor(Color.parseColor(color_wechat))
        btn_confirm.setEnabled(true)

        pcall(function()
            local intent = Intent()
            intent.setComponent(ComponentName("com.tencent.mm", "com.tencent.mm.ui.LauncherUI"))
            activity.startActivity(intent)
        end)
    end

    btn_confirm.onClick = function()
        if current_game_id == "" then
            showToast(T("请先在设置中绑定真实游戏ID"))
            return
        end
        local contact = contact_input.getText().toString()
        if contact:match("^%s*$") then
            showToast(T("请先填写联系方式"))
            return
        end
        dialog.dismiss()
        AlertDialog.Builder(activity)
            .setTitle(T("确认订单信息"))
            .setMessage(T("您的和平精英真实ID为：\n\n【 ") .. current_game_id .. T(" 】\n\n请确认无误。"))
            .setPositiveButton(T("确认无误"), {
                onClick = function()
                    if order_saved then return end
                    order_saved = true
                    -- 只有用户确认后才记录，状态先标记为“待确认”
                    local now = getCurrentTime()
                    local order = {
                        time = now,
                        user = current_user_name,
                        game_id = current_game_id,
                        contact = contact,
                        item = title_text,
                        price = price_text,
                        status = "pending",
                        status_time = now,
                        order_id = makeOrderId(),
                    }
                    local orders = parseOrderRecords(order_records)
                    orders[#orders + 1] = order
                    saveOrderRecords(orders)
                    sp.edit().putString("contact", contact).commit()
                    ensureNotificationPermission()
                    showToast(T("订单已提交，等待客服确认"))
                end
            }).setNegativeButton(T("返回修改"), nil).show()
    end
    dialog.show()
end

-- ==========================================
-- 5. 管理员面板
-- ==========================================
showAdminPanel = function()
    local admin_layout = LinearLayout(activity)
    admin_layout.setOrientation(LinearLayout.VERTICAL)
    admin_layout.setBackgroundColor(Color.parseColor(color_bg))
    admin_layout.setPadding(50, safeTop, 50, 50)

    local title = TextView(activity)
    title.setText(T("管理员控制台"))
    title.setTextColor(Color.parseColor(color_accent))
    title.setTextSize(24)
    title.setTypeface(nil, Typeface.BOLD)
    title.setPadding(0, 0, 0, 30)
    admin_layout.addView(title)

    local btn_edit_price = Button(activity)
    btn_edit_price.setText(T("修改服务价格"))
    btn_edit_price.setTextColor(Color.WHITE)
    btn_edit_price.setBackgroundColor(Color.parseColor(color_qq))
    admin_layout.addView(btn_edit_price, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130))

    local btn_view_orders = Button(activity)
    btn_view_orders.setText(T("查看订单记录"))
    btn_view_orders.setTextColor(Color.WHITE)
    btn_view_orders.setBackgroundColor(Color.parseColor(color_wechat))
    local lp_btn = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130)
    lp_btn.setMargins(0, 20, 0, 0)
    admin_layout.addView(btn_view_orders, lp_btn)
    
    local btn_admin_snow = Button(activity)
    btn_admin_snow.setText(T("播放全屏恶搞特效"))
    btn_admin_snow.setTextColor(Color.BLACK)
    btn_admin_snow.setBackgroundColor(Color.parseColor(color_vip))
    local lp_snow = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130)
    lp_snow.setMargins(0, 20, 0, 0)
    admin_layout.addView(btn_admin_snow, lp_snow)

    btn_admin_snow.onClick = function()
        createVipTrollEffect()
    end

    -- 上架新订单
    local btn_add_order = Button(activity)
    btn_add_order.setText(T("上架新订单"))
    btn_add_order.setTextColor(Color.BLACK)
    btn_add_order.setBackgroundColor(Color.parseColor(color_qq))
    local lp_add = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130)
    lp_add.setMargins(0, 20, 0, 0)
    admin_layout.addView(btn_add_order, lp_add)

    local btn_manage_orders = Button(activity)
    btn_manage_orders.setText(T("管理已上架订单") .. " (" .. #custom_orders .. ")")
    btn_manage_orders.setTextColor(Color.WHITE)
    btn_manage_orders.setBackgroundColor(Color.parseColor(color_card))
    local lp_manage = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120)
    lp_manage.setMargins(0, 16, 0, 0)
    admin_layout.addView(btn_manage_orders, lp_manage)

    btn_add_order.onClick = function()
        local dlg_view = LinearLayout(activity)
        dlg_view.setOrientation(LinearLayout.VERTICAL)
        dlg_view.setBackgroundColor(Color.parseColor(color_bg))
        dlg_view.setPadding(dp(22), dp(22), dp(22), dp(18))

        local t_title = TextView(activity)
        t_title.setText(T("上架新订单"))
        t_title.setTextColor(Color.parseColor(color_accent))
        t_title.setTextSize(18)
        t_title.setTypeface(nil, Typeface.BOLD)
        dlg_view.addView(t_title)

        local t_hint = TextView(activity)
        t_hint.setText(T("订单名称"))
        t_hint.setTextColor(Color.parseColor(color_text_sub))
        t_hint.setTextSize(11)
        t_hint.setPadding(0, dp(10), 0, dp(4))
        dlg_view.addView(t_hint)

        local name_input = EditText(activity)
        name_input.setHint(T("订单名称"))
        name_input.setTextColor(Color.WHITE)
        name_input.setBackgroundColor(Color.parseColor(color_card))
        name_input.setPadding(dp(14), dp(10), dp(14), dp(10))
        dlg_view.addView(name_input, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

        local avatar_row = LinearLayout(activity)
        avatar_row.setOrientation(LinearLayout.HORIZONTAL)
        avatar_row.setGravity(Gravity.CENTER_VERTICAL)
        avatar_row.setPadding(0, dp(16), 0, dp(6))
        dlg_view.addView(avatar_row)

        local preview = ImageView(activity)
        preview.setBackgroundDrawable(ovalBg("#5A1018"))
        avatar_row.addView(preview, LinearLayout.LayoutParams(dp(52), dp(52)))

        local btn_pick = TextView(activity)
        btn_pick.setText(T("从相册选择"))
        btn_pick.setTextColor(Color.WHITE)
        btn_pick.setTextSize(12)
        btn_pick.setGravity(Gravity.CENTER)
        btn_pick.setPadding(dp(14), dp(10), dp(14), dp(10))
        btn_pick.setBackgroundDrawable(roundedBg(color_card, 16, "#44FFFFFF", 1))
        local lp_pick = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp_pick.setMargins(dp(14), 0, 0, 0)
        avatar_row.addView(btn_pick, lp_pick)

        local btn_default = TextView(activity)
        btn_default.setText(T("使用默认头像"))
        btn_default.setTextColor(Color.parseColor(color_text_sub))
        btn_default.setTextSize(11)
        btn_default.setPadding(dp(10), 0, 0, 0)
        avatar_row.addView(btn_default)

        local function refreshPreview()
            local d = nil
            if pending_order_avatar ~= nil then
                d = drawableFromFile(pending_order_avatar)
            end
            if d == nil then d = loadLocalImage("avatar") end
            if d == nil then d = loadLocalImage("emblem") end
            if d ~= nil then preview.setImageDrawable(d) end
        end
        refreshPreview()
        add_order_preview_view = preview

        btn_pick.onClick = function()
            add_order_preview_view = preview
            local ok = pcall(function()
                local intent = Intent(Intent.ACTION_PICK)
                intent.setType("image/*")
                activity.startActivityForResult(intent, 1001)
            end)
            if not ok then showToast(T("选择失败")) end
        end

        btn_default.onClick = function()
            pending_order_avatar = nil
            refreshPreview()
        end

        local btn_row = LinearLayout(activity)
        btn_row.setOrientation(LinearLayout.HORIZONTAL)
        local lp_row = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp_row.setMargins(0, dp(18), 0, 0)
        dlg_view.addView(btn_row, lp_row)

        local btn_cancel = Button(activity)
        btn_cancel.setText(T("取消"))
        btn_cancel.setTextColor(Color.WHITE)
        btn_cancel.setBackgroundColor(Color.parseColor(color_button_dark))
        btn_row.addView(btn_cancel, LinearLayout.LayoutParams(0, dp(46), 1))

        local btn_ok = Button(activity)
        btn_ok.setText(T("上架"))
        btn_ok.setTextColor(Color.parseColor(color_bg))
        btn_ok.setBackgroundColor(Color.parseColor(color_accent))
        local lp_ok = LinearLayout.LayoutParams(0, dp(46), 1)
        lp_ok.setMargins(dp(10), 0, 0, 0)
        btn_row.addView(btn_ok, lp_ok)

        local dialog = AlertDialog.Builder(activity, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
            .setView(dlg_view).create()
        dialog.getWindow().setBackgroundDrawable(ColorDrawable(0x00000000))

        btn_cancel.onClick = function()
            pending_order_avatar = nil
            add_order_preview_view = nil
            dialog.dismiss()
        end

        btn_ok.onClick = function()
            local nm = name_input.getText().toString()
            nm = nm:gsub("|", " "):gsub("[\r\n]", " ")
            if nm == "" then
                showToast(T("名称不能为空"))
                return
            end
            table.insert(custom_orders, { name = nm, avatar = pending_order_avatar or "" })
            saveCustomOrders()
            pending_order_avatar = nil
            add_order_preview_view = nil
            showToast(T("已上架"))
            dialog.dismiss()
            btn_manage_orders.setText(T("管理已上架订单") .. " (" .. #custom_orders .. ")")
        end

        dialog.show()
    end

    btn_manage_orders.onClick = function()
        local box = LinearLayout(activity)
        box.setOrientation(LinearLayout.VERTICAL)
        box.setBackgroundColor(Color.parseColor(color_bg))
        box.setPadding(dp(20), dp(20), dp(20), dp(16))

        local t_title = TextView(activity)
        t_title.setText(T("管理已上架订单"))
        t_title.setTextColor(Color.parseColor(color_accent))
        t_title.setTextSize(17)
        t_title.setTypeface(nil, Typeface.BOLD)
        box.addView(t_title)

        local list = ScrollView(activity)
        local list_content = LinearLayout(activity)
        list_content.setOrientation(LinearLayout.VERTICAL)
        list_content.setPadding(0, dp(10), 0, dp(8))
        list.addView(list_content)
        box.addView(list, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, dp(300)))

        local dialog = nil

        local function rebuild()
            list_content.removeAllViews()
            if #custom_orders == 0 then
                local empty = TextView(activity)
                empty.setText(T("暂无上架订单"))
                empty.setTextColor(Color.parseColor(color_text_sub))
                empty.setTextSize(12)
                empty.setPadding(dp(4), dp(12), 0, 0)
                list_content.addView(empty)
                return
            end
            for i = 1, #custom_orders do
                local item = custom_orders[i]
                local row = LinearLayout(activity)
                row.setOrientation(LinearLayout.HORIZONTAL)
                row.setGravity(Gravity.CENTER_VERTICAL)
                row.setPadding(dp(4), dp(8), dp(4), dp(8))

                local av = ImageView(activity)
                local d = nil
                if item.avatar ~= "" then d = drawableFromFile(item.avatar) end
                if d == nil then d = loadLocalImage("avatar") end
                if d ~= nil then av.setImageDrawable(d) end
                row.addView(av, LinearLayout.LayoutParams(dp(34), dp(34)))

                local tv = TextView(activity)
                tv.setText(item.name)
                tv.setTextColor(Color.WHITE)
                tv.setTextSize(14)
                tv.setPadding(dp(10), 0, 0, 0)
                row.addView(tv, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))

                local del = TextView(activity)
                del.setText(T("删除"))
                del.setTextColor(Color.parseColor(color_accent))
                del.setTextSize(12)
                del.setPadding(dp(10), dp(6), dp(4), dp(6))
                row.addView(del)

                local idx = i
                del.onClick = function()
                    table.remove(custom_orders, idx)
                    saveCustomOrders()
                    showToast(T("已删除"))
                    rebuild()
                    btn_manage_orders.setText(T("管理已上架订单") .. " (" .. #custom_orders .. ")")
                end

                list_content.addView(row)
                local line = TextView(activity)
                line.setBackgroundColor(Color.parseColor("#22FFFFFF"))
                list_content.addView(line, LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, 1))
            end
        end
        rebuild()

        local btn_close = Button(activity)
        btn_close.setText(T("关闭"))
        btn_close.setTextColor(Color.WHITE)
        btn_close.setBackgroundColor(Color.parseColor(color_button_dark))
        box.addView(btn_close, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, dp(46)))

        dialog = AlertDialog.Builder(activity, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
            .setView(box).create()
        dialog.getWindow().setBackgroundDrawable(ColorDrawable(0x00000000))
        btn_close.onClick = function() dialog.dismiss() end
        dialog.show()
    end

    local btn_back = Button(activity)
    btn_back.setText(T("退出管理员模式"))
    btn_back.setTextColor(Color.parseColor(color_text_main))
    btn_back.setBackgroundColor(Color.parseColor(color_card))
    local lp_back = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130)
    lp_back.setMargins(0, 40, 0, 0)
    admin_layout.addView(btn_back, lp_back)

    -- 修改价格弹窗
    btn_edit_price.onClick = function()
        local dialog_view = LinearLayout(activity)
        dialog_view.setOrientation(LinearLayout.VERTICAL)
        dialog_view.setBackgroundColor(Color.parseColor(color_card))
        dialog_view.setPadding(50, 50, 50, 50)

        local tv_d_title = TextView(activity)
        tv_d_title.setText(T("修改价格"))
        tv_d_title.setTextColor(Color.parseColor(color_accent))
        tv_d_title.setTextSize(20)
        tv_d_title.setTypeface(nil, Typeface.BOLD)
        tv_d_title.setPadding(0, 0, 0, 20)
        dialog_view.addView(tv_d_title)

        local function createPriceInput(hint, current_val)
            local tv = TextView(activity)
            tv.setText(hint)
            tv.setTextColor(Color.parseColor(color_text_sub))
            tv.setTextSize(12)
            dialog_view.addView(tv)

            local et = EditText(activity)
            et.setText(current_val)
            et.setTextColor(Color.parseColor(color_text_main))
            et.setBackgroundColor(Color.parseColor(color_bg))
            et.setPadding(20, 20, 20, 20)
            local lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
            lp.setMargins(0, 5, 0, 20)
            dialog_view.addView(et, lp)
            return et
        end

        local et_peiw = createPriceInput(T("地铁保底单"), price_peiw)
        local et_dailian = createPriceInput(T("极限撤离"), price_dailian)
        local et_zhidao = createPriceInput(T("黑门摸金 少于四根金条不要钱"), price_zhidao)
        local et_guzhi = createPriceInput(T("苏皖南清图 少一个人全额退款"), price_guzhi)

        local btn_layout = LinearLayout(activity)
        btn_layout.setOrientation(LinearLayout.HORIZONTAL)
        dialog_view.addView(btn_layout, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

        local btn_cancel = Button(activity)
        btn_cancel.setText(T("取消"))
        btn_cancel.setTextColor(Color.WHITE)
        btn_cancel.setBackgroundColor(Color.parseColor(color_button_dark))
        btn_layout.addView(btn_cancel, LinearLayout.LayoutParams(0, 100, 1))

        local btn_save = Button(activity)
        btn_save.setText(T("保存"))
        btn_save.setTextColor(Color.WHITE)
        btn_save.setBackgroundColor(Color.parseColor(color_qq))
        local lp_save = LinearLayout.LayoutParams(0, 100, 1)
        lp_save.setMargins(20, 0, 0, 0)
        btn_layout.addView(btn_save, lp_save)

        local dialog = AlertDialog.Builder(activity, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
            .setView(dialog_view).create()
        dialog.getWindow().setBackgroundDrawable(ColorDrawable(0x00000000))

        btn_cancel.onClick = function() dialog.dismiss() end
        btn_save.onClick = function()
            local editor = sp.edit()
            editor.putString("price_peiw", et_peiw.getText().toString())
            editor.putString("price_dailian", et_dailian.getText().toString())
            editor.putString("price_zhidao", et_zhidao.getText().toString())
            editor.putString("price_guzhi", et_guzhi.getText().toString())
            editor.commit()
            reloadPrices()
            showToast(T("价格已更新！"))
            dialog.dismiss()
        end
        dialog.show()
    end

    -- 查看订单：可以逐单修改状态
    btn_view_orders.onClick = function() showOrderRecordsDialog() end

    btn_back.onClick = function() loadMainUI("settings") end
    setContentViewWithSnow(admin_layout)
end

return true
