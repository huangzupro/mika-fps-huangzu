/* ak47.js — 低模 AK-47 / AKM（纯 Three.js 图元拼装，无外部贴图）
 * 用法：const gun = createAK47();  枪口朝 -Z，原点在机匣中心，全长约 1.0
 * 依赖：全局 THREE（r128 及以上）
 */
(function (global) {
  'use strict';

  var MAT = null;
  function mats() {
    if (MAT) return MAT;
    MAT = {
      wood:  new THREE.MeshStandardMaterial({ color: 0x8a4a22, roughness: 0.72, metalness: 0.05 }),
      woodD: new THREE.MeshStandardMaterial({ color: 0x5d2f16, roughness: 0.78, metalness: 0.05 }),
      steel: new THREE.MeshStandardMaterial({ color: 0x2c333c, roughness: 0.42, metalness: 0.85 }),
      dark:  new THREE.MeshStandardMaterial({ color: 0x15181d, roughness: 0.55, metalness: 0.7 }),
      bake:  new THREE.MeshStandardMaterial({ color: 0x3d2517, roughness: 0.7,  metalness: 0.12 })
    };
    return MAT;
  }

  function box(g, mat, w, h, d, x, y, z, rx, ry, rz) {
    var m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);
    m.position.set(x, y, z);
    m.rotation.set(rx || 0, ry || 0, rz || 0);
    g.add(m);
    return m;
  }

  // 沿 Z 轴的圆柱（默认圆柱是沿 Y 轴）
  function tube(g, mat, r, len, x, y, z, seg) {
    var m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, len, seg || 12), mat);
    m.rotation.x = Math.PI / 2;
    m.position.set(x, y, z);
    g.add(m);
    return m;
  }

  // 弯曲弹匣：侧视轮廓用二次贝塞尔取中线，向两侧偏移成带状，再挤出厚度
  function magazine() {
    var M = mats();
    var N = 14, half = 0.036, thick = 0.055;
    var P0 = [0.0, 0.0], P1 = [0.02, -0.20], P2 = [0.19, -0.31];
    var top = [], bot = [];
    for (var i = 0; i <= N; i++) {
      var t = i / N, u = 1 - t;
      var fx = u * u * P0[0] + 2 * u * t * P1[0] + t * t * P2[0];
      var fy = u * u * P0[1] + 2 * u * t * P1[1] + t * t * P2[1];
      // 切线
      var dx = 2 * u * (P1[0] - P0[0]) + 2 * t * (P2[0] - P1[0]);
      var dy = 2 * u * (P1[1] - P0[1]) + 2 * t * (P2[1] - P1[1]);
      var L = Math.hypot(dx, dy) || 1;
      var nx = -dy / L, ny = dx / L;      // 法线
      top.push([fx + nx * half, fy + ny * half]);
      bot.push([fx - nx * half, fy - ny * half]);
    }
    var shape = new THREE.Shape();
    shape.moveTo(top[0][0], top[0][1]);
    for (var a = 1; a < top.length; a++) shape.lineTo(top[a][0], top[a][1]);
    for (var b = bot.length - 1; b >= 0; b--) shape.lineTo(bot[b][0], bot[b][1]);
    shape.closePath();

    var geo = new THREE.ExtrudeGeometry(shape, { depth: thick, bevelEnabled: true, bevelThickness: 0.004, bevelSize: 0.004, bevelSegments: 1, curveSegments: 1 });
    geo.center();
    var mesh = new THREE.Mesh(geo, M.dark);
    // 轮廓平面是 XY，挤出方向 Z：转成 X 方向挤出、X 方向轮廓对应枪的前后
    mesh.rotation.y = Math.PI / 2;
    mesh.position.set(0, -0.185, -0.135);
    return mesh;
  }

  function createAK47(opts) {
    opts = opts || {};
    var M = mats();
    var gun = new THREE.Group();
    gun.name = 'AK47';

    /* ---------- 机匣 ---------- */
    box(gun, M.steel, 0.100, 0.120, 0.300, 0, 0, -0.130);      // 机匣主体
    box(gun, M.steel, 0.096, 0.030, 0.290, 0, 0.070, -0.130);   // 防尘盖
    box(gun, M.dark,  0.090, 0.014, 0.070, 0, 0.088, -0.265);   // 照门座
    box(gun, M.dark,  0.012, 0.020, 0.012, 0, 0.100, -0.272);   // 照门缺口
    box(gun, M.dark,  0.014, 0.014, 0.130, 0.052, 0.020, -0.060); // 右侧快慢机
    box(gun, M.steel, 0.020, 0.020, 0.070, 0.056, 0.045, -0.020); // 拉机柄

    /* ---------- 枪托 ---------- */
    box(gun, M.wood, 0.058, 0.115, 0.300, 0, -0.015, 0.145, -0.045); // 托身
    box(gun, M.dark, 0.062, 0.130, 0.020, 0, -0.022, 0.292, -0.045); // 托底板
    box(gun, M.steel, 0.060, 0.040, 0.030, 0, 0.030, 0.010);         // 托座

    /* ---------- 护木 ---------- */
    box(gun, M.wood,  0.086, 0.080, 0.210, 0, -0.008, -0.395);        // 下护木
    box(gun, M.woodD, 0.078, 0.052, 0.170, 0, 0.060, -0.380);         // 上护木
    box(gun, M.dark,  0.090, 0.020, 0.030, 0, -0.010, -0.505);        // 护木前卡箍
    box(gun, M.dark,  0.090, 0.020, 0.030, 0, -0.010, -0.300);        // 护木后卡箍

    /* ---------- 枪管 / 导气管 ---------- */
    tube(gun, M.steel, 0.021, 0.150, 0, 0.078, -0.440);               // 导气管
    box(gun, M.dark, 0.052, 0.052, 0.048, 0, 0.062, -0.520);          // 导气箍
    tube(gun, M.steel, 0.015, 0.240, 0, 0.024, -0.610);               // 枪管
    tube(gun, M.dark,  0.006, 0.170, 0, -0.026, -0.600);              // 通条
    box(gun, M.dark, 0.046, 0.075, 0.055, 0, 0.052, -0.630);          // 准星座
    box(gun, M.dark, 0.010, 0.055, 0.014, 0, 0.100, -0.632);          // 准星柱
    box(gun, M.dark, 0.006, 0.045, 0.010, 0.024, 0.100, -0.632);      // 护翼
    box(gun, M.dark, 0.006, 0.045, 0.010, -0.024, 0.100, -0.632);     // 护翼
    tube(gun, M.dark, 0.019, 0.075, 0, 0.024, -0.765);                // 枪口装置
    box(gun, M.dark, 0.030, 0.030, 0.030, 0, 0.024, -0.795, 0.5);     // 斜切枪口帽

    /* ---------- 弹匣 / 握把 / 扳机 ---------- */
    gun.add(magazine());
    box(gun, M.bake, 0.045, 0.165, 0.062, 0, -0.150, 0.030, 0.30);    // 握把
    box(gun, M.dark, 0.028, 0.010, 0.120, 0, -0.092, -0.040);         // 扳机护圈底
    box(gun, M.dark, 0.010, 0.045, 0.010, 0, -0.070, 0.010);          // 护圈后立柱
    box(gun, M.dark, 0.012, 0.035, 0.010, 0, -0.066, -0.045, 0.25);   // 扳机

    /* ---------- 小件 ---------- */
    box(gun, M.steel, 0.012, 0.040, 0.020, -0.048, 0.010, -0.020);    // 左侧铆钉座
    tube(gun, M.dark, 0.010, 0.020, 0, -0.062, -0.240);               // 弹匣卡笋

    var s = opts.scale || 1;
    gun.scale.setScalar(s);
    gun.userData.muzzle = new THREE.Vector3(0, 0.024 * s, -0.80 * s);  // 枪口位置（供枪焰/弹壳用）
    return gun;
  }

  global.createAK47 = createAK47;
})(typeof window !== 'undefined' ? window : globalThis);
