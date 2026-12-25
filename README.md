# 圣园未花 · 3D 枪战

MMD 模型 + three.js 的 3D 射击游戏，支持局域网联机。

## 网页版

浏览器直接打开 `枪战-联机.html` 就能玩，不用安装。

## 安卓安装包（APK）

> ⚠️ **下面三个文件必须全部下载，缺一个都装不上。**

| 文件 | 大小 |
| --- | --- |
| `聖園ミカ Gunfight_5.56.3.zip` | 4.2 MB |
| `聖園ミカ Gunfight_5.56.3.z01` | 20 MB |
| `聖園ミカ Gunfight_5.56.3.z02` | 20 MB |

**下载步骤：**

1. 把上面三个文件**全部下载**下来
2. 放在**同一个文件夹**里，**文件名不要改**
3. 只解压 `聖園ミカ Gunfight_5.56.3.zip` 这一个，它会自动把 `.z01` `.z02` 合并进来
4. 解压出来的 APK 直接安装

**只下载 zip 一个是解压不开的**，一定要三个一起下。

## 自己搭服务器

```bash
npm install
node server.js
```

Render 部署：Build Command 填 `npm install`，Start Command 填 `node server.js`。

---

## PL 电竞俱乐部（Android / AndLua）

《和平精英》陪玩/代练服务的 AndLua 客户端，v4.70。

- APK：`apk/PL电竞_4.70.apk`
- 源码：`plclub/`
- 详见 [plclub/README.md](plclub/README.md)
