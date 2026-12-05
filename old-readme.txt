<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<title>3D 枪战 · 横屏</title>
<style>
*{margin:0;padding:0;box-sizing:border-box;-webkit-tap-highlight-color:transparent}
html,body{height:100%;overflow:hidden;background:#05070f;color:#dff6ff;font-family:ui-monospace,Menlo,Consolas,"PingFang SC",sans-serif;touch-action:none;user-select:none;overscroll-behavior:none}
canvas{display:block;width:100%;height:100%}
#hud{position:fixed;inset:0;z-index:5;pointer-events:none;padding:calc(14px + env(safe-area-inset-top)) 18px calc(14px + env(safe-area-inset-bottom))}
.top{display:flex;justify-content:space-between;align-items:flex-start}
.stat span{font-size:10px;letter-spacing:.2em;color:#6cb7cc}
.stat b{display:block;font-size:24px;letter-spacing:.06em;color:#eafeff;text-shadow:0 0 16px rgba(34,230,255,.55)}
.stat.r{text-align:right}
#waveTag{position:absolute;left:50%;top:calc(18px + env(safe-area-inset-top));transform:translateX(-50%);font-size:11px;letter-spacing:.25em;color:#46e6ff;padding:5px 14px;border:1px solid rgba(70,230,255,.3);border-radius:99px;background:rgba(2,10,20,.45)}
#cross{position:absolute;left:50%;top:50%;width:22px;height:22px;transform:translate(-50%,-50%);opacity:.9}
#cross i{position:absolute;background:#57f2ff;box-shadow:0 0 6px #57f2ff}
#cross i:nth-child(1){left:10px;top:0;width:2px;height:7px}
#cross i:nth-child(2){left:10px;bottom:0;width:2px;height:7px}
#cross i:nth-child(3){left:0;top:10px;width:7px;height:2px}
#cross i:nth-child(4){right:0;top:10px;width:7px;height:2px}
#cross i:nth-child(5){left:9px;top:9px;width:4px;height:4px;border-radius:50%;background:#fff}
#hit{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);color:#fff;font-size:26px;font-weight:700;opacity:0;text-shadow:0 0 12px #57f2ff}
#hit.on{animation:hit .25s ease-out}
@keyframes hit{0%{opacity:1;transform:translate(-50%,-50%) scale(.5)}100%{opacity:0;transform:translate(-50%,-50%) scale(1.6)}}
#ammo{position:absolute;left:50%;bottom:calc(26px + env(safe-area-inset-bottom));transform:translateX(-50%);text-align:center;pointer-events:auto;cursor:pointer}
#ammo b{font-size:34px;color:#fff;text-shadow:0 0 20px rgba(70,230,255,.6)}
#ammo span{display:block;font-size:10px;letter-spacing:.2em;color:#6cb7cc;margin-top:2px}
#banner{position:fixed;left:50%;top:26%;transform:translate(-50%,-50%);z-index:6;font-size:clamp(22px,6vw,36px);font-weight:700;letter-spacing:.2em;color:#fff;opacity:0;pointer-events:none;white-space:nowrap;text-shadow:0 0 20px #24e7ff,0 0 50px #ff2e88}
#banner.on{animation:bn 1.7s ease-out}
@keyframes bn{0%{opacity:0;transform:translate(-50%,10px) scale(.95)}15%,65%{opacity:1;transform:translate(-50%,0) scale(1)}100%{opacity:0;transform:translate(-50%,-14px) scale(1.04)}}
#hurt{position:fixed;inset:0;z-index:4;pointer-events:none;opacity:0;transition:opacity .35s;background:radial-gradient(ellipse at center,transparent 35%,rgba(255,20,80,.55) 100%)}
#hurt.on{opacity:1;transition:none}
/* 血条 */
#hpBar{position:relative;display:block;width:clamp(112px,26vw,168px);height:17px;margin-left:auto;border:1px solid rgba(70,230,255,.42);border-radius:3px;background:rgba(3,10,20,.75);overflow:hidden;box-shadow:0 0 14px rgba(70,230,255,.14)}
#hpFill{position:absolute;top:0;left:0;bottom:0;width:100%;background:linear-gradient(90deg,#22e6a4,#57f2ff);box-shadow:0 0 16px rgba(70,230,255,.55);transition:width .18s ease,background .3s}
#hpBar.low #hpFill{background:linear-gradient(90deg,#ff2e88,#ff9a4d)}
#hpBar b{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:10px;letter-spacing:.06em;color:#04222c;text-shadow:0 0 5px rgba(255,255,255,.4)}
#hpBar.low b{color:#fff;text-shadow:0 1px 3px rgba(0,0,0,.7)}
/* 升级卡片 */
#cards{z-index:30}
.cardBox{width:min(94vw,900px);text-align:center}
.cardHead{font-size:clamp(13px,2.8vh,19px);letter-spacing:.16em;color:#bff4ff;margin-bottom:clamp(10px,2.6vh,22px)}
.cardHead span{color:#ff2e88}
.cardHead em{font-style:normal;display:block;margin-top:6px;font-size:10px;letter-spacing:.32em;color:#5d9caf}
.cardRow{display:grid;grid-template-columns:repeat(3,1fr);gap:clamp(8px,1.6vw,18px)}
.card{display:flex;flex-direction:column;align-items:center;gap:6px;padding:clamp(12px,2.6vh,22px) 10px;font:inherit;color:#dff6ff;cursor:pointer;border:1px solid rgba(70,230,255,.3);border-radius:6px;background:linear-gradient(170deg,rgba(10,30,52,.92),rgba(3,7,15,.95));box-shadow:0 0 26px rgba(70,230,255,.08);transition:transform .14s,border-color .2s,box-shadow .2s}
.card:active{transform:scale(.97)}
.card:hover{border-color:#57f2ff;box-shadow:0 0 30px rgba(70,230,255,.32)}
.card .ico{font-style:normal;font-size:clamp(22px,4.6vh,34px);line-height:1;color:#57f2ff;text-shadow:0 0 16px rgba(87,242,255,.7)}
.card b{font-size:clamp(13px,2.4vh,16px);letter-spacing:.1em}
.card span{font-size:clamp(10px,1.8vh,12px);line-heig<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<title>3D 枪战 · 横屏</title>
<style>
*{margin:0;padding:0;box-sizing:border-box;-webkit-tap-highlight-color:transparent}
html,body{height:100%;overflow:hidden;background:#05070f;color:#dff6ff;font-family:ui-monospace,Menlo,Consolas,"PingFang SC",sans-serif;touch-action:none;user-select:none;overscroll-behavior:none}
canvas{display:block;width:100%;height:100%}
#hud{position:fixed;inset:0;z-index:5;pointer-events:none;padding:calc(14px + env(safe-area-inset-top)) 18px calc(14px + env(safe-area-inset-bottom))}
.top{display:flex;justify-content:space-between;align-items:flex-start}
.stat span{font-size:10px;letter-spacing:.2em;color:#6cb7cc}
.stat b{display:block;font-size:24px;letter-spacing:.06em;color:#eafeff;text-shadow:0 0 16px rgba(34,230,255,.55)}
.stat.r{text-align:right}
#waveTag{position:absolute;left:50%;top:calc(18px + env(safe-area-inset-top));transform:translateX(-50%);font-size:11px;letter-spacing:.25em;color:#46e6ff;padding:5px 14px;border:1px solid rgba(70,230,255,.3);border-radius:99px;background:rgba(2,10,20,.45)}
#cross{position:absolute;left:50%;top:50%;width:22px;height:22px;transform:translate(-50%,-50%);opacity:.9}
#cross i{position:absolute;background:#57f2ff;box-shadow:0 0 6px #57f2ff}
#cross i:nth-child(1){left:10px;top:0;width:2px;height:7px}
#cross i:nth-child(2){left:10px;bottom:0;width:2px;height:7px}
#cross i:nth-child(3){left:0;top:10px;width:7px;height:2px}
#cross i:nth-child(4){right:0;top:10px;width:7px;height:2px}
#cross i:nth-child(5){left:9px;top:9px;width:4px;height:4px;border-radius:50%;background:#fff}
#hit{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);color:#fff;font-size:26px;font-weight:700;opacity:0;text-shadow:0 0 12px #57f2ff}
#hit.on{animation:hit .25s ease-out}
@keyframes hit{0%{opacity:1;transform:translate(-50%,-50%) scale(.5)}100%{opacity:0;transform:translate(-50%,-50%) scale(1.6)}}
#ammo{position:absolute;left:50%;bottom:calc(26px + env(safe-area-inset-bottom));transform:translateX(-50%);text-align:center;pointer-events:auto;cursor:pointer}
#ammo b{font-size:34px;color:#fff;text-shadow:0 0 20px rgba(70,230,255,.6)}
#ammo span{display:block;font-size:10px;letter-spacing:.2em;color:#6cb7cc;margin-top:2px}
#banner{position:fixed;left:50%;top:26%;transform:translate(-50%,-50%);z-index:6;font-size:clamp(22px,6vw,36px);font-weight:700;letter-spacing:.2em;color:#fff;opacity:0;pointer-events:none;white-space:nowrap;text-shadow:0 0 20px #24e7ff,0 0 50px #ff2e88}
#banner.on{animation:bn 1.7s ease-out}
@keyframes bn{0%{opacity:0;transform:translate(-50%,10px) scale(.95)}15%,65%{opacity:1;transform:translate(-50%,0) scale(1)}100%{opacity:0;transform:translate(-50%,-14px) scale(1.04)}}
#hurt{position:fixed;inset:0;z-index:4;pointer-events:none;opacity:0;transition:opacity .35s;background:radial-gradient(ellipse at center,transparent 35%,rgba(255,20,80,.55) 100%)}
#hurt.on{opacity:1;transition:none}
/* 血条 */
#hpBar{position:relative;display:block;width:clamp(112px,26vw,168px);height:17px;margin-left:auto;border:1px solid rgba(70,230,255,.42);border-radius:3px;background:rgba(3,10,20,.75);overflow:hidden;box-shadow:0 0 14px rgba(70,230,255,.14)}
#hpFill{position:absolute;top:0;left:0;bottom:0;width:100%;background:linear-gradient(90deg,#22e6a4,#57f2ff);box-shadow:0 0 16px rgba(70,230,255,.55);transition:width .18s ease,background .3s}
#hpBar.low #hpFill{background:linear-gradient(90deg,#ff2e88,#ff9a4d)}
#hpBar b{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:10px;letter-spacing:.06em;color:#04222c;text-shadow:0 0 5px rgba(255,255,255,.4)}
#hpBar.low b{color:#fff;text-shadow:0 1px 3px rgba(0,0,0,.7)}
/* 升级卡片 */
#cards{z-index:30}
.cardBox{width:min(94vw,900px);text-align:center}
.cardHead{font-size:clamp(13px,2.8vh,19px);letter-spacing:.16em;color:#bff4ff;margin-bottom:clamp(10px,2.6vh,22px)}
.cardHead span{color:#ff2e88}
.cardHead em{font-style:normal;display:block;margin-top:6px;font-size:10px;letter-spacing:.32em;color:#5d9caf}
.cardRow{display:grid;grid-template-columns:repeat(3,1fr);gap:clamp(8px,1.6vw,18px)}
.card{display:flex;flex-direction:column;align-items:center;gap:6px;padding:clamp(12px,2.6vh,22px) 10px;font:inherit;color:#dff6ff;cursor:pointer;border:1px solid rgba(70,230,255,.3);border-radius:6px;background:linear-gradient(170deg,rgba(10,30,52,.92),rgba(3,7,15,.95));box-shadow:0 0 26px rgba(70,230,255,.08);transition:transform .14s,border-color .2s,box-shadow .2s}
.card:active{transform:scale(.97)}
.card:hover{border-color:#57f2ff;box-shadow:0 0 30px rgba(70,230,255,.32)}
.card .ico{font-style:normal;font-size:clamp(22px,4.6vh,34px);line-height:1;color:#57f2ff;text-shadow:0 0 16px rgba(87,242,255,.7)}
.card b{font-size:clamp(13px,2.4vh,16px);letter-spacing:.1em}
.card span{font-size:clamp(10px,1.8vh,12px);line-heig
