-- ==========================================
-- main.lua —— 启动入口：加载 core.lua，构建界面并启动
-- 请与 core.lua 放在同一目录，并让本文件作为项目入口。
-- ==========================================
require "core"

-- ==========================================
-- 6. 构建主界面
-- ==========================================
function buildHomeLayout()
  local home_layout = LinearLayout(activity)
  home_layout.setOrientation(LinearLayout.VERTICAL)
  home_layout.setBackgroundColor(Color.TRANSPARENT)
  home_layout.setPadding(0, safeTop, 0, 0)

  -- ---------- 顶栏 ----------
  local top_bar = LinearLayout(activity)
  top_bar.setOrientation(LinearLayout.HORIZONTAL)
  top_bar.setGravity(Gravity.CENTER_VERTICAL)
  top_bar.setPadding(dp(26), 0, dp(26), 0)
  home_layout.addView(top_bar, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(74)))

  local ny_banner = newYearBanner("❖  2027 · 新春快乐 · 马飞天下  ❖")
  local lp_ny = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(34))
  lp_ny.setMargins(dp(24), 0, dp(24), dp(4))
  home_layout.addView(ny_banner, lp_ny)

  local avatar_box = FrameLayout(activity)
  avatar_box.setBackgroundDrawable(ovalBg(nil, color_accent, 2))
  top_bar.addView(avatar_box, LinearLayout.LayoutParams(dp(44), dp(44)))

  local avatar_drawable = loadLocalImage("avatar")
  if avatar_drawable ~= nil then
    local av = ImageView(activity)
    av.setImageDrawable(avatar_drawable)
    avatar_box.addView(av, FrameLayout.LayoutParams(dp(36), dp(36), Gravity.CENTER))
   else
    local avatar_inner = TextView(activity)
    avatar_inner.setText("PL")
    avatar_inner.setTextColor(Color.parseColor(color_accent))
    avatar_inner.setTextSize(12)
    avatar_inner.setTypeface(nil, Typeface.BOLD)
    avatar_inner.setGravity(Gravity.CENTER)
    avatar_inner.setBackgroundDrawable(ovalBg("#5A1018"))
    avatar_box.addView(avatar_inner, FrameLayout.LayoutParams(dp(36), dp(36), Gravity.CENTER))
  end

  local name_box = LinearLayout(activity)
  name_box.setOrientation(LinearLayout.VERTICAL)
  name_box.setPadding(dp(12), 0, 0, 0)
  local user_welcome = TextView(activity)
  user_welcome.setText(current_user_name)
  user_welcome.setTextColor(Color.parseColor(is_vip and color_vip or color_text_main))
  user_welcome.setTextSize(17)
  user_welcome.setTypeface(nil, Typeface.BOLD)
  name_box.addView(user_welcome)
  local user_sub = TextView(activity)
  user_sub.setText(is_vip and "VIP MEMBER · PL CLUB" or "PLAYER · PL CLUB")
  user_sub.setTextColor(Color.parseColor(color_text_sub))
  user_sub.setTextSize(9)
  user_sub.setPadding(0, dp(2), 0, 0)
  name_box.addView(user_sub)
  top_bar.addView(name_box, LinearLayout.LayoutParams(0, -2, 1))

  -- 【提升按钮】打开 VIP 开屏动画选择器
  local btn_promote = TextView(activity)
  btn_promote.setText("★  " .. T("提升"))
  btn_promote.setTextColor(Color.parseColor(color_vip))
  btn_promote.setTextSize(11)
  btn_promote.setTypeface(nil, Typeface.BOLD)
  btn_promote.setGravity(Gravity.CENTER)
  btn_promote.setPadding(dp(16), dp(8), dp(16), dp(8))
  btn_promote.setBackgroundDrawable(roundedBg("#5A1410", 30, color_gold, 1))
  local lp_promote = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
  lp_promote.setMargins(dp(8), 0, 0, 0)
  top_bar.addView(btn_promote, lp_promote)
  pressable(btn_promote, function() showSplashPicker() end)

  local scroll = ScrollView(activity)
  scroll.setVerticalScrollBarEnabled(false)
  home_layout.addView(scroll, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

  local content = LinearLayout(activity)
  content.setOrientation(LinearLayout.VERTICAL)
  content.setPadding(dp(24), dp(8), dp(24), dp(28))
  scroll.addView(content, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

  local animated = {}

  -- ---------- 主卡片（品牌图铺满） ----------
  local hero = makeCard(22, color_card)
  local hero_h = dp(178)
  content.addView(hero, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, hero_h))

  local emblem = loadLocalImage("emblem")
  local hero_bg = ImageView(activity)
  if emblem ~= nil then
    fillImage(hero_bg, emblem)
   else
    hero_bg.setImageBitmap(gradientBitmap(40, { 255, 92, 16, 24 }, { 255, 34, 6, 12 }))
    pcall(function() hero_bg.setScaleType(ImageView.ScaleType.FIT_XY) end)
  end
  hero.addView(hero_bg, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

  local hero_tint = View(activity)
  local hero_tint_bg = GradientDrawable()
  hero_tint_bg.setOrientation(GradientDrawable.Orientation.TOP_BOTTOM)
  hero_tint_bg.setColors({ Color.parseColor("#22D62828"), Color.parseColor("#99000000") })
  hero_tint.setBackgroundDrawable(hero_tint_bg)
  hero.addView(hero_tint, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

  -- 左上角小标
  local hero_tag = TextView(activity)
  hero_tag.setText("PL  ·  ARES  CONVOY")
  hero_tag.setTextColor(Color.parseColor(color_gold_soft))
  hero_tag.setTextSize(9)
  trackLetters(hero_tag, 0.12)
  hero_tag.setPadding(dp(18), dp(14), 0, 0)
  hero.addView(hero_tag, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT))

  local id_chip = TextView(activity)
  id_chip.setText(T("游戏ID: ") .. (current_game_id ~= "" and current_game_id or T("未绑定")))
  id_chip.setTextColor(Color.parseColor(color_gold_soft))
  id_chip.setTextSize(9)
  id_chip.setPadding(dp(10), dp(6), dp(10), dp(6))
  id_chip.setBackgroundDrawable(roundedBg("#99000000", 12, "#66F4C95D", 1))
  local lp_chip = FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT,
  Gravity.TOP | Gravity.RIGHT)
  lp_chip.setMargins(0, dp(14), dp(16), 0)
  hero.addView(id_chip, lp_chip)

  local hero_info = LinearLayout(activity)
  hero_info.setOrientation(LinearLayout.VERTICAL)
  hero_info.setPadding(dp(18), 0, dp(18), dp(16))
  hero.addView(hero_info, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT,
  Gravity.BOTTOM))

  local vip_row = LinearLayout(activity)
  vip_row.setOrientation(LinearLayout.HORIZONTAL)
  vip_row.setGravity(Gravity.CENTER_VERTICAL)
  local vip_dot = TextView(activity)
  vip_dot.setBackgroundDrawable(ovalBg(is_vip and color_vip or color_accent))
  vip_row.addView(vip_dot, LinearLayout.LayoutParams(dp(6), dp(6)))
  local vip_tag = TextView(activity)
  vip_tag.setText(is_vip and "  VIP  ACTIVE" or "  MEMBER")
  vip_tag.setTextColor(Color.parseColor(is_vip and color_vip or color_accent))
  vip_tag.setTextSize(9)
  trackLetters(vip_tag, 0.1)
  vip_row.addView(vip_tag)
  hero_info.addView(vip_row)

  local tv_status_val = TextView(activity)
  tv_status_val.setText(is_vip and "Blue  Active / VIP" or T("Blue  Active / 穷 人"))
  tv_status_val.setTextColor(Color.WHITE)
  tv_status_val.setTextSize(21)
  tv_status_val.setTypeface(nil, Typeface.BOLD)
  tv_status_val.setPadding(0, dp(4), 0, 0)
  hero_info.addView(tv_status_val)


  -- ---------- 打开游戏 ----------
  local cta = makeCard(18, color_card_inner)
  local cta_h = dp(58)
  local lp_cta = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, cta_h)
  lp_cta.setMargins(0, dp(12), 0, dp(22))
  content.addView(cta, lp_cta)
  pcall(function() cta.setBackgroundDrawable(roundedBg(color_card_inner, 18, color_gold, 1)) end)

  local cta_text = TextView(activity)
  cta_text.setText("▶    " .. T("打开和平精英"))
  cta_text.setTextColor(Color.parseColor(color_accent))
  cta_text.setTextSize(16)
  cta_text.setTypeface(nil, Typeface.BOLD)
  cta_text.setGravity(Gravity.CENTER)
  cta.addView(cta_text, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

  pressable(cta, function()
    local success = pcall(function()
      local intent = Intent()
      intent.setComponent(ComponentName("com.tencent.tmgp.pubgmhd", "com.epicgames.ue4.SplashActivity"))
      activity.startActivity(intent)
    end)
    if not success then showToast(T("未检测到《和平精英》")) end
  end)

  -- ---------- 分区标题 ----------
  local sec_row = LinearLayout(activity)
  sec_row.setOrientation(LinearLayout.HORIZONTAL)
  sec_row.setGravity(Gravity.CENTER_VERTICAL)
  sec_row.setPadding(0, dp(4), 0, dp(14))
  content.addView(sec_row, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

  local sec_bar = TextView(activity)
  sec_bar.setBackgroundDrawable(roundedBg(color_accent, 2))
  sec_row.addView(sec_bar, LinearLayout.LayoutParams(dp(4), dp(16)))

  local tv_grid_title = TextView(activity)
  tv_grid_title.setText(T("专属服务价格表"))
  tv_grid_title.setTextColor(Color.parseColor(color_text_main))
  tv_grid_title.setTextSize(16)
  tv_grid_title.setTypeface(nil, Typeface.BOLD)
  tv_grid_title.setPadding(dp(8), 0, 0, 0)
  sec_row.addView(tv_grid_title, LinearLayout.LayoutParams(0, -2, 1))

  local sec_count = TextView(activity)
  sec_count.setText("04  ITEMS")
  sec_count.setTextColor(Color.parseColor(color_text_sub))
  sec_count.setTextSize(9)
  trackLetters(sec_count, 0.08)
  sec_row.addView(sec_count)

  -- ---------- 服务卡片 ----------
  local grid_layout = GridLayout(activity)
  grid_layout.setColumnCount(2)
  grid_layout.setRowCount(2)
  content.addView(grid_layout, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

  local function serviceBackdrop(img_name, icon_label)
    local drawable = loadLocalImage(img_name)
    if drawable ~= nil then
      local iv = ImageView(activity)
      fillImage(iv, drawable)
      return iv
    end
    local box = FrameLayout(activity)
    box.setBackgroundColor(Color.parseColor(color_card_inner))
    local big = TextView(activity)
    big.setText(icon_label or "PL")
    big.setTextSize(52)
    big.setTypeface(nil, Typeface.BOLD)
    big.setTextColor(Color.parseColor("#3DF4C95D"))
    big.setGravity(Gravity.CENTER)
    box.addView(big, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    return box
  end

  local function createServiceCard(img_name, title_text, price_text, icon_label)
    local card = makeCard(18, color_card)

    local inner = FrameLayout(activity)
    inner.setBackgroundColor(Color.parseColor(color_card_inner))

    local bg = serviceBackdrop(img_name, icon_label)
    inner.addView(bg, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    local col = LinearLayout(activity)
    col.setOrientation(LinearLayout.VERTICAL)
    col.setPadding(dp(14), 0, dp(14), dp(12))
    inner.addView(col, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT,
    Gravity.BOTTOM))

    local tv_title = TextView(activity)
    tv_title.setText(title_text)
    tv_title.setTextColor(Color.WHITE)
    tv_title.setTextSize(13)
    tv_title.setTypeface(nil, Typeface.BOLD)
    tv_title.setMaxLines(2)
    col.addView(tv_title)

    local price_row = LinearLayout(activity)
    price_row.setOrientation(LinearLayout.HORIZONTAL)
    price_row.setGravity(Gravity.CENTER_VERTICAL)
    price_row.setPadding(0, dp(6), 0, 0)
    col.addView(price_row)

    local tv_price = TextView(activity)
    tv_price.setText(price_text)
    tv_price.setTextColor(Color.parseColor(color_accent))
    tv_price.setTextSize(17)
    tv_price.setTypeface(nil, Typeface.BOLD)
    price_row.addView(tv_price, LinearLayout.LayoutParams(0, -2, 1))

    local go = TextView(activity)
    go.setText(T("立即下单") .. "  ›")
    go.setTextColor(Color.parseColor(color_text_sub))
    go.setTextSize(9)
    price_row.addView(go)

    card.addView(inner, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    pressable(card, function() showPayDialog(title_text, price_text) end)

    local lp_card_item = GridLayout.LayoutParams()
    lp_card_item.columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1, 1.0)
    lp_card_item.width = 0
    lp_card_item.height = dp(160)
    lp_card_item.setMargins(dp(6), dp(6), dp(6), dp(6))
    card.setLayoutParams(lp_card_item)
    return card
  end

  -- 管理员上架的自定义订单
  local function createCustomCard(order)
    local card = makeCard(18, color_card)

    local inner = FrameLayout(activity)
    inner.setBackgroundColor(Color.parseColor(color_card_inner))

    local drawable = nil
    if order.avatar ~= nil and order.avatar ~= "" then
      drawable = drawableFromFile(order.avatar)
    end
    if drawable == nil then drawable = loadLocalImage("emblem") end

    if drawable ~= nil then
      local iv = ImageView(activity)
      fillImage(iv, drawable)
      inner.addView(iv, FrameLayout.LayoutParams(
      FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
     else
      local big = TextView(activity)
      big.setText("PL")
      big.setTextSize(52)
      big.setTypeface(nil, Typeface.BOLD)
      big.setTextColor(Color.parseColor("#3DF4C95D"))
      big.setGravity(Gravity.CENTER)
      big.setBackgroundDrawable(gradientBitmap(160, { 255, 80, 14, 22 }, { 255, 30, 6, 10 }))
      inner.addView(big, FrameLayout.LayoutParams(
      FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    end

    local badge = TextView(activity)
    badge.setText(T("自定义"))
    badge.setTextColor(Color.WHITE)
    badge.setTextSize(8)
    badge.setPadding(dp(6), dp(3), dp(6), dp(3))
    badge.setBackgroundDrawable(roundedBg("#99000000", 8, "#66F4C95D", 1))
    local lp_badge = FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT)
    lp_badge.setMargins(dp(10), dp(10), 0, 0)
    inner.addView(badge, lp_badge)

    local col = LinearLayout(activity)
    col.setOrientation(LinearLayout.VERTICAL)
    col.setPadding(dp(14), 0, dp(14), dp(12))
    inner.addView(col, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT,
    Gravity.BOTTOM))

    local tv_title = TextView(activity)
    tv_title.setText(order.name)
    tv_title.setTextColor(Color.WHITE)
    tv_title.setTextSize(13)
    tv_title.setTypeface(nil, Typeface.BOLD)
    tv_title.setMaxLines(2)
    col.addView(tv_title)

    local price_row = LinearLayout(activity)
    price_row.setOrientation(LinearLayout.HORIZONTAL)
    price_row.setGravity(Gravity.CENTER_VERTICAL)
    price_row.setPadding(0, dp(6), 0, 0)
    col.addView(price_row)

    local tv_price = TextView(activity)
    tv_price.setText(T("面议"))
    tv_price.setTextColor(Color.parseColor(color_accent))
    tv_price.setTextSize(17)
    tv_price.setTypeface(nil, Typeface.BOLD)
    price_row.addView(tv_price, LinearLayout.LayoutParams(0, -2, 1))

    local go = TextView(activity)
    go.setText(T("立即下单") .. "  ›")
    go.setTextColor(Color.parseColor(color_text_sub))
    go.setTextSize(9)
    price_row.addView(go)

    card.addView(inner, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    pressable(card, function() showPayDialog(order.name, T("面议")) end)

    local lp_card_item = GridLayout.LayoutParams()
    lp_card_item.columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1, 1.0)
    lp_card_item.width = 0
    lp_card_item.height = dp(160)
    lp_card_item.setMargins(dp(6), dp(6), dp(6), dp(6))
    card.setLayoutParams(lp_card_item)
    return card
  end

  local card_views = {}
  card_views[1] = createServiceCard("a", T("地铁保底单"), price_peiw, "地")
  card_views[2] = createServiceCard("s", T("极限撤离"), price_dailian, "极")
  card_views[3] = createServiceCard("d", T("黑门摸金 少于4根金条不付钱"), price_zhidao, "黑")
  card_views[4] = createServiceCard("f", T("苏尔南清图单，不清不要钱"), price_guzhi, "苏")
  for i = 1, #custom_orders do
    card_views[#card_views + 1] = createCustomCard(custom_orders[i])
  end

  grid_layout.setRowCount(math.ceil(#card_views / 2))
  for i = 1, #card_views do grid_layout.addView(card_views[i]) end
  pcall(function()
    sec_count.setText(string.format("%02d  ITEMS", #card_views))
  end)

  -- ---------- 入场动画 ----------
  pcall(function()
    home_layout.post(Runnable({ run = function()
        enterAnim(hero, 0, 30, 0.97)
        enterAnim(cta, 90, 24)
        enterAnim(sec_row, 170, 20)
        for i = 1, 4 do
          enterAnim(card_views[i], 230 + (i - 1) * 80, 30, 0.95)
        end
      end }))
  end)

  return home_layout
end

-- ==========================================
-- 6.1 订单页（用户）
-- ==========================================
function buildOrdersLayout()
  local page = LinearLayout(activity)
  page.setOrientation(LinearLayout.VERTICAL)
  page.setPadding(0, safeTop, 0, 0)

  local title = TextView(activity)
  title.setText(T("我的订单"))
  title.setTextColor(Color.parseColor(color_text_main))
  title.setTextSize(24)
  title.setTypeface(nil, Typeface.BOLD)
  title.setPadding(dp(24), dp(14), dp(24), 0)
  page.addView(title)

  local sub_title = TextView(activity)
  sub_title.setText("PL CLUB · ORDERS")
  sub_title.setTextColor(Color.parseColor(color_text_sub))
  sub_title.setTextSize(10)
  trackLetters(sub_title, 0.08)
  sub_title.setPadding(dp(24), dp(4), dp(24), dp(14))
  page.addView(sub_title)

  local ny_banner = newYearBanner("❖  2027 · 新春快乐  ❖")
  local lp_ny = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(34))
  lp_ny.setMargins(dp(24), 0, dp(24), dp(12))
  page.addView(ny_banner, lp_ny)

  local scroll = ScrollView(activity)
  page.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

  local content = LinearLayout(activity)
  content.setOrientation(LinearLayout.VERTICAL)
  content.setPadding(dp(24), 0, dp(24), dp(40))
  scroll.addView(content)

  local orders = parseOrderRecords(order_records)
  local mine = {}
  for i = #orders, 1, -1 do
    if orders[i].user == current_user_name then
      mine[#mine + 1] = orders[i]
    end
  end

  if #mine == 0 then
    local empty = makeCard(18, color_card)
    content.addView(empty, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(180)))
    local empty_box = LinearLayout(activity)
    empty_box.setOrientation(LinearLayout.VERTICAL)
    empty_box.setGravity(Gravity.CENTER)
    empty.addView(empty_box, FrameLayout.LayoutParams(
    FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    local e1 = TextView(activity)
    e1.setText(T("暂无订单"))
    e1.setTextColor(Color.parseColor(color_text_main))
    e1.setTextSize(16)
    e1.setTypeface(nil, Typeface.BOLD)
    e1.setGravity(Gravity.CENTER)
    empty_box.addView(e1)

    local e2 = TextView(activity)
    e2.setText(T("下单后会显示在这里"))
    e2.setTextColor(Color.parseColor(color_text_sub))
    e2.setTextSize(11)
    e2.setGravity(Gravity.CENTER)
    e2.setPadding(0, dp(8), 0, 0)
    empty_box.addView(e2)
   else
    local status_colors = {
      pending = color_accent,
      confirmed = "#7FB3FF",
      processing = color_accent,
      done = color_wechat,
      cancelled = "#9A9A9A",
    }
    for _, order in ipairs(mine) do
      local card = makeCard(18, color_card)
      local lp = LinearLayout.LayoutParams(
      LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
      lp.setMargins(0, 0, 0, dp(10))
      content.addView(card, lp)

      local row = LinearLayout(activity)
      row.setOrientation(LinearLayout.HORIZONTAL)
      row.setPadding(dp(16), dp(14), dp(16), dp(14))
      card.addView(row, LinearLayout.LayoutParams(
      LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

      local col = LinearLayout(activity)
      col.setOrientation(LinearLayout.VERTICAL)
      row.addView(col, LinearLayout.LayoutParams(
      0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))

      local item = TextView(activity)
      item.setText(order.item)
      item.setTextColor(Color.parseColor(color_text_main))
      item.setTextSize(14)
      item.setTypeface(nil, Typeface.BOLD)
      item.setMaxLines(2)
      col.addView(item)

      local meta = TextView(activity)
      meta.setText(order.time)
      meta.setTextColor(Color.parseColor(color_text_sub))
      meta.setTextSize(10)
      meta.setPadding(0, dp(6), 0, 0)
      col.addView(meta)

      local right = LinearLayout(activity)
      right.setOrientation(LinearLayout.VERTICAL)
      right.setGravity(Gravity.END)
      row.addView(right, LinearLayout.LayoutParams(
      LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))

      local price = TextView(activity)
      price.setText(order.price)
      price.setTextColor(Color.parseColor(color_accent))
      price.setTextSize(15)
      price.setTypeface(nil, Typeface.BOLD)
      right.addView(price)

      local sid = normalizeOrderStatus(order.status)
      local sc = status_colors[sid] or color_text_sub
      local chip = TextView(activity)
      chip.setText(orderStatusText(order.status))
      chip.setTextColor(Color.parseColor(sc))
      chip.setTextSize(9)
      chip.setPadding(dp(8), dp(4), dp(8), dp(4))
      chip.setBackgroundDrawable(roundedBg("#33000000", 10, sc, 1))
      local lp_chip = LinearLayout.LayoutParams(
      LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
      lp_chip.setMargins(0, dp(6), 0, 0)
      right.addView(chip, lp_chip)

      pressable(card, function()
        AlertDialog.Builder(activity)
        .setTitle(order.item)
        .setMessage(formatOrderRecord(order))
        .setPositiveButton(T("我知道了"), nil).show()
      end)
    end
  end

  return page
end

-- ==========================================
-- 6.2 客服页
-- ==========================================
function buildSupportLayout()
  local page = LinearLayout(activity)
  page.setOrientation(LinearLayout.VERTICAL)
  page.setPadding(0, safeTop, 0, 0)

  local title = TextView(activity)
  title.setText(T("客服中心"))
  title.setTextColor(Color.parseColor(color_text_main))
  title.setTextSize(24)
  title.setTypeface(nil, Typeface.BOLD)
  title.setPadding(dp(24), dp(14), dp(24), 0)
  page.addView(title)

  local sub_title = TextView(activity)
  sub_title.setText("PL CLUB · SUPPORT")
  sub_title.setTextColor(Color.parseColor(color_text_sub))
  sub_title.setTextSize(10)
  trackLetters(sub_title, 0.08)
  sub_title.setPadding(dp(24), dp(4), dp(24), dp(14))
  page.addView(sub_title)

  local ny_banner = newYearBanner("❖  2027 · 新春快乐  ❖")
  local lp_ny = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(34))
  lp_ny.setMargins(dp(24), 0, dp(24), dp(12))
  page.addView(ny_banner, lp_ny)

  local scroll = ScrollView(activity)
  page.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

  local content = LinearLayout(activity)
  content.setOrientation(LinearLayout.VERTICAL)
  content.setPadding(dp(24), 0, dp(24), dp(40))
  scroll.addView(content)

  local function sectionCard(heading)
    local card = makeCard(18, color_card)
    local lp = LinearLayout.LayoutParams(
    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    lp.setMargins(0, 0, 0, dp(12))
    content.addView(card, lp)

    local box = LinearLayout(activity)
    box.setOrientation(LinearLayout.VERTICAL)
    box.setPadding(dp(16), dp(14), dp(16), dp(14))
    card.addView(box, LinearLayout.LayoutParams(
    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local h = TextView(activity)
    h.setText(heading)
    h.setTextColor(Color.parseColor(color_accent))
    h.setTextSize(11)
    h.setTypeface(nil, Typeface.BOLD)
    h.setPadding(0, 0, 0, dp(8))
    box.addView(h)
    return box
  end

  -- 联系方式
  local contact_box = sectionCard(T("联系方式"))
  local contact_val = TextView(activity)
  local saved_contact = sp.getString("contact", "")
  contact_val.setText(saved_contact ~= "" and saved_contact or T("未填写"))
  contact_val.setTextColor(Color.parseColor(color_text_main))
  contact_val.setTextSize(15)
  contact_box.addView(contact_val)

  local btn_edit_contact = TextView(activity)
  btn_edit_contact.setText(T("修改联系方式"))
  btn_edit_contact.setTextColor(Color.parseColor(color_bg))
  btn_edit_contact.setTextSize(12)
  btn_edit_contact.setGravity(Gravity.CENTER)
  btn_edit_contact.setPadding(dp(14), dp(10), dp(14), dp(10))
  btn_edit_contact.setBackgroundDrawable(roundedBg(color_accent, 16))
  local lp_edit = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
  lp_edit.setMargins(0, dp(12), 0, 0)
  contact_box.addView(btn_edit_contact, lp_edit)

  pressable(btn_edit_contact, function()
    local input = EditText(activity)
    styleInput(input)
    input.setText(saved_contact)
    input.setHint(T("联系方式（微信/QQ/手机号）"))
    AlertDialog.Builder(activity)
    .setTitle(T("修改联系方式"))
    .setView(input)
    .setPositiveButton(T("保存"), {
      onClick = function()
        local v = input.getText().toString()
        sp.edit().putString("contact", v).commit()
        showToast(T("已保存"))
        loadMainUI("support")
      end
    })
    .setNegativeButton(T("取消"), nil)
    .show()
  end)

  -- 服务说明
  local info_box = sectionCard(T("服务说明"))
  local steps = {
    T("选择服务，支付后在应用内确认订单并填写联系方式。"),
    T("客服确认后开始服务，订单状态可在「订单」中查看。"),
    T("账号、订单和 VIP 状态仅保存在本机。"),
  }
  for i = 1, #steps do
    local row = LinearLayout(activity)
    row.setOrientation(LinearLayout.HORIZONTAL)
    row.setPadding(0, 0, 0, dp(8))

    local num = TextView(activity)
    num.setText(tostring(i))
    num.setTextColor(Color.parseColor(color_bg))
    num.setTextSize(10)
    num.setGravity(Gravity.CENTER)
    num.setBackgroundDrawable(ovalBg(color_accent))
    row.addView(num, LinearLayout.LayoutParams(dp(20), dp(20)))

    local txt = TextView(activity)
    txt.setText(steps[i])
    txt.setTextColor(Color.parseColor(color_text_sub))
    txt.setTextSize(12)
    txt.setPadding(dp(10), 0, 0, 0)
    row.addView(txt, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))
    info_box.addView(row)
  end

  -- 快捷按钮
  local btn_orders = Button(activity)
  btn_orders.setText(T("查看订单"))
  btn_orders.setTextColor(Color.WHITE)
  btn_orders.setBackgroundColor(Color.parseColor(color_qq))
  content.addView(btn_orders, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(56)))
  btn_orders.onClick = function() loadMainUI("orders") end

  local btn_wechat = Button(activity)
  btn_wechat.setText(T("打开微信"))
  btn_wechat.setTextColor(Color.WHITE)
  btn_wechat.setBackgroundColor(Color.parseColor(color_wechat))
  local lp_wx = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(56))
  lp_wx.setMargins(0, dp(10), 0, 0)
  content.addView(btn_wechat, lp_wx)
  btn_wechat.onClick = function()
    local ok = pcall(function()
      local intent = Intent()
      intent.setComponent(ComponentName("com.tencent.mm", "com.tencent.mm.ui.LauncherUI"))
      activity.startActivity(intent)
    end)
    if not ok then showToast(T("未检测到微信")) end
  end

  return page
end

-- ==========================================
-- 6.3 会员页
-- ==========================================
function buildVipLayout()
  local page = LinearLayout(activity)
  page.setOrientation(LinearLayout.VERTICAL)
  page.setPadding(0, safeTop, 0, 0)

  local title = TextView(activity)
  title.setText(T("会员中心"))
  title.setTextColor(Color.parseColor(color_text_main))
  title.setTextSize(24)
  title.setTypeface(nil, Typeface.BOLD)
  title.setPadding(dp(24), dp(14), dp(24), 0)
  page.addView(title)

  local sub_title = TextView(activity)
  sub_title.setText("PL CLUB · VIP")
  sub_title.setTextColor(Color.parseColor(color_text_sub))
  sub_title.setTextSize(10)
  trackLetters(sub_title, 0.08)
  sub_title.setPadding(dp(24), dp(4), dp(24), dp(14))
  page.addView(sub_title)

  local ny_banner = newYearBanner("❖  2027 · 新春快乐  ❖")
  local lp_ny = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(34))
  lp_ny.setMargins(dp(24), 0, dp(24), dp(12))
  page.addView(ny_banner, lp_ny)

  local scroll = ScrollView(activity)
  page.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

  local content = LinearLayout(activity)
  content.setOrientation(LinearLayout.VERTICAL)
  content.setPadding(dp(24), 0, dp(24), dp(40))
  scroll.addView(content)

  -- 会员状态卡
  local status_card = makeCard(18, color_card)
  content.addView(status_card, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(170)))
  local status_box = LinearLayout(activity)
  status_box.setOrientation(LinearLayout.VERTICAL)
  status_box.setGravity(Gravity.CENTER)
  status_card.addView(status_box, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

  local status_tag = TextView(activity)
  status_tag.setText(is_vip and "VIP MEMBER" or "FREE MEMBER")
  status_tag.setTextColor(Color.parseColor(is_vip and color_vip or color_text_sub))
  status_tag.setTextSize(10)
  trackLetters(status_tag, 0.1)
  status_tag.setGravity(Gravity.CENTER)
  status_box.addView(status_tag)

  local status_name = TextView(activity)
  status_name.setText(is_vip and T("您已是 VIP") or T("普通用户"))
  status_name.setTextColor(Color.parseColor(is_vip and color_vip or color_text_main))
  status_name.setTextSize(26)
  status_name.setTypeface(nil, Typeface.BOLD)
  status_name.setGravity(Gravity.CENTER)
  status_name.setPadding(0, dp(8), 0, dp(14))
  status_box.addView(status_name)

  local btn_activate = TextView(activity)
  btn_activate.setText(is_vip and T("您已是 VIP") or T("立即激活"))
  btn_activate.setTextColor(Color.parseColor(color_bg))
  btn_activate.setTextSize(13)
  btn_activate.setTypeface(nil, Typeface.BOLD)
  btn_activate.setGravity(Gravity.CENTER)
  btn_activate.setPadding(dp(26), dp(12), dp(26), dp(12))
  btn_activate.setBackgroundDrawable(roundedBg(color_vip, 22))
  status_box.addView(btn_activate)

  pressable(btn_activate, function()
    if is_vip then
      showToast(T("您已经是 VIP 会员了！"))
      return
    end
    promptVipActivation(function() loadMainUI("vip") end)
  end)

  -- 会员权益
  local benefit_title = TextView(activity)
  benefit_title.setText(T("会员权益"))
  benefit_title.setTextColor(Color.parseColor(color_text_main))
  benefit_title.setTextSize(16)
  benefit_title.setTypeface(nil, Typeface.BOLD)
  benefit_title.setPadding(0, dp(22), 0, dp(12))
  content.addView(benefit_title)

  local function benefitRow(label, sub, available, onClick)
    local row = LinearLayout(activity)
    row.setOrientation(LinearLayout.HORIZONTAL)
    row.setGravity(Gravity.CENTER_VERTICAL)
    row.setBackgroundDrawable(roundedBg(color_card, 14, color_gold, 1))
    row.setPadding(dp(16), dp(14), dp(16), dp(14))
    local lp = LinearLayout.LayoutParams(
    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    lp.setMargins(0, 0, 0, dp(10))
    content.addView(row, lp)

    local bar = TextView(activity)
    bar.setBackgroundDrawable(roundedBg(color_accent, 2))
    row.addView(bar, LinearLayout.LayoutParams(dp(3), dp(16)))

    local col = LinearLayout(activity)
    col.setOrientation(LinearLayout.VERTICAL)
    col.setPadding(dp(12), 0, 0, 0)
    row.addView(col, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))

    local tv = TextView(activity)
    tv.setText(label)
    tv.setTextColor(Color.parseColor(color_text_main))
    tv.setTextSize(14)
    col.addView(tv)

    local sv = TextView(activity)
    sv.setText(sub)
    sv.setTextColor(Color.parseColor(color_text_sub))
    sv.setTextSize(10)
    sv.setPadding(0, dp(3), 0, 0)
    col.addView(sv)

    local arrow = TextView(activity)
    arrow.setText(available and "›" or "🔒")
    arrow.setTextColor(Color.parseColor(color_text_sub))
    arrow.setTextSize(18)
    row.addView(arrow)

    pressable(row, onClick)
    return row
  end

  benefitRow(T("专属开屏动画"), is_vip and T("选择开屏动画") or T("开通 VIP 解锁 5 款酷炫开屏动画"), is_vip, function()
    if not is_vip then
      promptVipActivation(function() loadMainUI("vip") end)
      return
    end
    showSplashPicker()
  end)

  benefitRow(T("全屏恶搞特效"), is_vip and T("点击开启") or T("开通 VIP 解锁 5 款酷炫开屏动画"), is_vip, function()
    if not is_vip then
      promptVipActivation(function() loadMainUI("vip") end)
      return
    end
    AlertDialog.Builder(activity)
    .setTitle(T("警告"))
    .setMessage(T("该特效会遮挡屏幕并播放高音量音频，确认要开启吗？\n(点击右上角红色按钮可强行关闭)"))
    .setPositiveButton(T("开启"), {
      onClick = function() createVipTrollEffect() end
    })
    .setNegativeButton(T("取消"), nil)
    .show()
  end)

  return page
end

function buildSettingsLayout()
  local set_layout = LinearLayout(activity)
  set_layout.setOrientation(LinearLayout.VERTICAL)
  set_layout.setBackgroundColor(Color.TRANSPARENT)
  set_layout.setPadding(0, safeTop, 0, 0)

  local title = TextView(activity)
  title.setText(T("设置"))
  title.setTextColor(Color.parseColor(color_text_main))
  title.setTextSize(24)
  title.setTypeface(nil, Typeface.BOLD)
  title.setPadding(dp(24), dp(14), dp(24), 0)
  set_layout.addView(title)

  local sub_title = TextView(activity)
  sub_title.setText("PL CLUB · " .. (is_vip and "VIP MEMBER" or "MEMBER"))
  sub_title.setTextColor(Color.parseColor(color_text_sub))
  sub_title.setTextSize(10)
  trackLetters(sub_title, 0.08)
  sub_title.setPadding(dp(24), dp(4), dp(24), dp(16))
  set_layout.addView(sub_title)

  local ny_banner = newYearBanner("❖  新春快乐 · 万事如意  ❖")
  local lp_ny = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(34))
  lp_ny.setMargins(dp(24), 0, dp(24), dp(12))
  set_layout.addView(ny_banner, lp_ny)

  local scroll = ScrollView(activity)
  set_layout.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

  local content = LinearLayout(activity)
  content.setOrientation(LinearLayout.VERTICAL)
  content.setPadding(dp(24), 0, dp(24), dp(40))
  scroll.addView(content)

  local function createSettingRow(title_str, onClick)
    local row = LinearLayout(activity)
    row.setOrientation(LinearLayout.HORIZONTAL)
    row.setGravity(Gravity.CENTER_VERTICAL)
    row.setBackgroundDrawable(roundedBg(color_card, 14, color_gold, 1))
    row.setPadding(dp(16), dp(14), dp(16), dp(14))
    local lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    lp.setMargins(0, 0, 0, dp(10))
    content.addView(row, lp)

    local bar = TextView(activity)
    bar.setBackgroundDrawable(roundedBg(color_accent, 2))
    row.addView(bar, LinearLayout.LayoutParams(dp(3), dp(16)))

    local tv = TextView(activity)
    tv.setText(title_str)
    tv.setTextColor(Color.parseColor(color_text_main))
    tv.setTextSize(15)
    tv.setPadding(dp(12), 0, 0, 0)
    row.addView(tv, LinearLayout.LayoutParams(0, -2, 1))

    local arrow = TextView(activity)
    arrow.setText("›")
    arrow.setTextColor(Color.parseColor(color_text_sub))
    arrow.setTextSize(20)
    row.addView(arrow)

    pressable(row, onClick)
    return row
  end

  createSettingRow(T("点击更换头像"), function()
    current_avatar_index = current_avatar_index + 1
    sp.edit().putInt("avatar", current_avatar_index).commit()
    loadMainUI("settings")
  end)

  createSettingRow(T("更改俱乐部名称"), function()
    local input = EditText(activity)
    styleInput(input)
    input.setText(current_user_name)
    AlertDialog.Builder(activity)
    .setTitle(T("修改名称")).setView(input)
    .setPositiveButton(T("保存"), {
      onClick = function()
        local new_name = input.getText().toString()
        if new_name ~= "" then
          current_user_name = new_name
          sp.edit().putString("username", new_name).commit()
          loadMainUI("settings")
        end
      end
    }).show()
  end)

  createSettingRow(T("修改和平精英真实ID"), function()
    local input = EditText(activity)
    styleInput(input)
    input.setText(current_game_id)
    AlertDialog.Builder(activity)
    .setTitle(T("修改真实ID")).setView(input)
    .setPositiveButton(T("保存"), {
      onClick = function()
        local new_id = input.getText().toString()
        current_game_id = new_id
        sp.edit().putString("game_id", new_id).commit()
        showToast(T("真实ID已更新"))
        loadMainUI("settings")
      end
    }).show()
  end)

  -- 语言切换
  createSettingRow(T("语言") .. " · " .. (LANG_LABEL[lang] or "中文"), function()
    showLanguageScreen(function() loadMainUI("settings") end)
  end)

  createSettingRow(T("屏幕下雪") .. " · " .. (snowEnabled and T("已开启") or T("已关闭")), function()
    snowEnabled = not snowEnabled
    sp.edit().putBoolean("snow_enabled", snowEnabled).commit()
    loadMainUI("settings")
  end)

  -- 图片资源诊断
  createSettingRow(T("图片资源检测"), function()
    AlertDialog.Builder(activity)
    .setTitle(T("图片资源检测"))
    .setMessage(imageDiagnostics())
    .setPositiveButton(T("我知道了"), nil).show()
  end)

  createSettingRow(T("关于应用"), function()
    AlertDialog.Builder(activity)
    .setTitle(T("关于应用"))
    .setMessage(T("应用名称：PL 电竞俱乐部\n\n开发者：huangzu\n\n版本号：v4.6.19"))
    .setPositiveButton(T("我知道了"), nil).show()
  end)

  createSettingRow(T("管理员模式"), function()
    local input = EditText(activity)
    styleInput(input)
    input.setHint(T("请输入管理员密码"))
    input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD)
    AlertDialog.Builder(activity)
    .setTitle(T("验证身份")).setView(input)
    .setPositiveButton(T("进入"), {
      onClick = function()
        if input.getText().toString() == "huangzuAOA" then
          showAdminPanel()
         else
          showToast(T("密码错误！"))
        end
      end
    }).show()
  end)

  local logout_btn = Button(activity)
  logout_btn.setText(T("退出登录"))
  logout_btn.setTextColor(Color.parseColor(color_accent))
  logout_btn.setBackgroundDrawable(roundedBg(color_card, 14, color_gold, 1))
  logout_btn.setTextSize(16)
  content.addView(logout_btn, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 150))

  logout_btn.onClick = function()
    AlertDialog.Builder(activity)
    .setTitle(T("确认退出")).setMessage(T("退出后需要重新登录，确定吗？"))
    .setPositiveButton(T("退出"), {
      onClick = function()
        -- 只退出当前账号，保留 VIP、价格、订单、自定义项目和语言设置
        sp.edit().remove("username").remove("game_id").commit()
        current_user_name = ""
        current_game_id = ""
        showLoginScreen()
      end
    }).setNegativeButton(T("取消"), nil).show()
  end

  return set_layout
end

-- ==========================================
-- 8. 加载整体框架
-- ==========================================
function makeErrorLayout(msg)
  local box = LinearLayout(activity)
  box.setOrientation(LinearLayout.VERTICAL)
  box.setBackgroundColor(Color.parseColor(color_bg))
  box.setGravity(Gravity.CENTER)
  box.setPadding(dp(28), dp(28), dp(28), dp(28))

  local title = TextView(activity)
  title.setText("界面加载出错")
  title.setTextColor(Color.parseColor(color_accent))
  title.setTextSize(18)
  title.setTypeface(nil, Typeface.BOLD)
  title.setGravity(Gravity.CENTER)
  box.addView(title)

  local detail = TextView(activity)
  detail.setText(tostring(msg))
  detail.setTextColor(Color.parseColor(color_text_sub))
  detail.setTextSize(11)
  detail.setGravity(Gravity.CENTER)
  detail.setPadding(0, dp(10), 0, dp(18))
  box.addView(detail)

  local retry = TextView(activity)
  retry.setText("点此重试")
  retry.setTextColor(Color.parseColor(color_bg))
  retry.setTextSize(14)
  retry.setGravity(Gravity.CENTER)
  retry.setPadding(dp(24), dp(12), dp(24), dp(12))
  retry.setBackgroundDrawable(roundedBg(color_accent, 24))
  retry.onClick = function() loadMainUI(current_tab) end
  box.addView(retry)
  return box
end

loadMainUI = function(active_tab)
  current_tab = active_tab or "home"

  local root_layout = LinearLayout(activity)
  root_layout.setOrientation(LinearLayout.VERTICAL)
  root_layout.setBackgroundColor(Color.parseColor(color_bg))

  local container = FrameLayout(activity)
  root_layout.addView(container, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

  local function buildTab(t)
    local ok, view = pcall(function()
      if t == "orders" then
        return buildOrdersLayout()
       elseif t == "support" then
        return buildSupportLayout()
       elseif t == "vip" then
        return buildVipLayout()
       elseif t == "settings" then
        return buildSettingsLayout()
      end
      return buildHomeLayout()
    end)
    if ok and view ~= nil then return view end
    return makeErrorLayout(view)
  end

  container.addView(buildTab(current_tab), FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

  -- ========== 底部磨砂玻璃胶囊导航（五板块） ==========
  local bar_holder = FrameLayout(activity)
  bar_holder.setPadding(dp(18), dp(8), dp(18), dp(14))
  root_layout.addView(bar_holder, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

  local track_h = dp(64)
  local track = FrameLayout(activity)
  track.setBackgroundDrawable(makeGlassPill(dp(32), 1))
  pcall(function() track.setElevation(dp(12)) end)
  bar_holder.addView(track, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, track_h))

  local tabs = {
    { key = "home", icon = "home" },
    { key = "orders", icon = "order" },
    { key = "support", icon = "chat" },
    { key = "vip", icon = "vip" },
    { key = "settings", icon = "mine" },
  }
  local key_index = { home = 1, orders = 2, support = 3, vip = 4, settings = 5 }
  local current_index = key_index[current_tab] or 1

  local inset = dp(7)
  local ind_size = dp(50)
  local indicator = FrameLayout(activity)
  local ind_bg = GradientDrawable()
  ind_bg.setShape(GradientDrawable.OVAL)
  ind_bg.setOrientation(GradientDrawable.Orientation.TOP_BOTTOM)
  ind_bg.setColors({ Color.parseColor("#FFFFFFFF"), Color.parseColor("#E8F2F2FF") })
  ind_bg.setStroke(dp(1), Color.parseColor("#99FFFFFF"))
  indicator.setBackgroundDrawable(ind_bg)
  pcall(function() indicator.setElevation(dp(6)) end)
  local lp_ind = FrameLayout.LayoutParams(ind_size, ind_size)
  lp_ind.topMargin = math.floor((track_h - ind_size) / 2)
  track.addView(indicator, lp_ind)

  local tab_bar = LinearLayout(activity)
  tab_bar.setOrientation(LinearLayout.HORIZONTAL)
  track.addView(tab_bar, FrameLayout.LayoutParams(
  FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

  local icons = {}
  for i, tab in ipairs(tabs) do
    local cell = FrameLayout(activity)
    tab_bar.addView(cell, LinearLayout.LayoutParams(
    0, LinearLayout.LayoutParams.MATCH_PARENT, 1))

    local off_iv = ImageView(activity)
    off_iv.setImageBitmap(makeNavIconBitmap(tab.icon, dp(26), "#F2FFFFFF"))
    off_iv.setScaleType(ImageView.ScaleType.FIT_CENTER)
    cell.addView(off_iv, FrameLayout.LayoutParams(dp(26), dp(26), Gravity.CENTER))

    local on_iv = ImageView(activity)
    on_iv.setImageBitmap(makeNavIconBitmap(tab.icon, dp(26), "#2B060A"))
    on_iv.setScaleType(ImageView.ScaleType.FIT_CENTER)
    on_iv.setAlpha(0)
    cell.addView(on_iv, FrameLayout.LayoutParams(dp(26), dp(26), Gravity.CENTER))

    icons[i] = { cell = cell, off = off_iv, on = on_iv }
  end

  local switching = false
  local ind_ready = false

  local function indicatorTarget(index)
    local w = track.getWidth()
    if w <= inset * 2 then return -1 end
    local cell_w = (w - inset * 2) / 5
    return inset + (index - 1) * cell_w + (cell_w - ind_size) / 2
  end

  local function applyIcons(index, animate)
    for i, ic in ipairs(icons) do
      local d = animate and 200 or 0
      local active = (i == index)
      ic.on.animate().alpha(active and 1 or 0).setDuration(d).start()
      ic.off.animate().alpha(active and 0 or 1).setDuration(d).start()
    end
  end

  local function moveIndicator(index, animate)
    local target = indicatorTarget(index)
    if target < 0 then return end
    ind_ready = true
    if animate then
      indicator.setScaleX(0.9)
      indicator.setScaleY(0.9)
      indicator.animate().translationX(target).scaleX(1).scaleY(1)
      .setDuration(320)
      .setInterpolator(OvershootInterpolator(1.1)).start()
     else
      indicator.setTranslationX(target)
      indicator.setScaleX(1)
      indicator.setScaleY(1)
    end
  end

  tab_bar.post(Runnable({ run = function()
      moveIndicator(current_index, false)
      applyIcons(current_index, false)
    end }))

  -- 兜底：极端情况下 post 早于测量，再补一次定位
  Handler().postDelayed(Runnable({ run = function()
      if not ind_ready then moveIndicator(current_index, false) end
    end }), 160)

  local function selectTab(index)
    if switching or index == current_index then return end
    switching = true
    local target_key = tabs[index].key
    current_index = index
    current_tab = target_key

    moveIndicator(index, true)
    applyIcons(index, true)

    local old = container.getChildAt(0)
    if old ~= nil then
      old.animate().alpha(0).translationY(-dp(8)).setDuration(140).start()
    end

    Handler().postDelayed(Runnable({ run = function()
        container.removeAllViews()
        local nv = buildTab(target_key)
        nv.setAlpha(0)
        nv.setTranslationY(dp(14))
        container.addView(nv, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        nv.animate().alpha(1).translationY(0).setDuration(230).start()
        switching = false
      end }), 140)
  end

  for i = 1, #tabs do
    icons[i].cell.onClick = function() selectTab(i) end
  end

  setContentViewWithSnow(root_layout)
end

-- ==========================================
-- 9. 注册与登录
-- ==========================================
-- 注册时暂存登录凭据，完成注册后再保存到本机
pending_login_account = ""
pending_login_password = ""

showRegisterScreen = function()
  local reg_page = LinearLayout(activity)
  reg_page.setOrientation(LinearLayout.VERTICAL)
  reg_page.setBackgroundColor(Color.parseColor(color_bg))

  local reg_scroll = ScrollView(activity)
  reg_scroll.setVerticalScrollBarEnabled(false)
  reg_page.addView(reg_scroll, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.MATCH_PARENT))

  local reg_layout = LinearLayout(activity)
  reg_layout.setOrientation(LinearLayout.VERTICAL)
  reg_layout.setBackgroundColor(Color.parseColor(color_bg))
  reg_layout.setGravity(Gravity.CENTER)
  reg_layout.setPadding(80, dp(40), 80, dp(40))
  reg_scroll.addView(reg_layout, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

  local reg_logo = loadLocalImage("emblem")
  if reg_logo ~= nil then
    local iv = ImageView(activity)
    iv.setImageDrawable(reg_logo)
    local lp_logo = LinearLayout.LayoutParams(dp(150), dp(105))
    lp_logo.setMargins(0, 0, 0, dp(10))
    reg_layout.addView(iv, lp_logo)
  end

  local reg_title = TextView(activity)
  reg_title.setText(T("完善你的档案"))
  reg_title.setTextColor(Color.parseColor(color_text_main))
  reg_title.setTextSize(28)
  reg_title.setTypeface(nil, Typeface.BOLD)
  reg_title.setGravity(Gravity.CENTER)
  reg_title.setPadding(0, 0, 0, 8)
  reg_layout.addView(reg_title)

  local reg_ny = TextView(activity)
  reg_ny.setText("2027 · 新春快乐")
  reg_ny.setTextColor(Color.parseColor(color_gold))
  reg_ny.setTextSize(13)
  reg_ny.setGravity(Gravity.CENTER)
  reg_ny.setPadding(0, 0, 0, 48)
  reg_layout.addView(reg_ny)

  local account_input = EditText(activity)
  styleInput(account_input)
  account_input.setHint(T("输入账号/邮箱"))
  account_input.setTextColor(Color.parseColor(color_text_main))
  if pending_login_account ~= "" then account_input.setText(pending_login_account) end
  reg_layout.addView(account_input, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110)))

  local pwd_input = EditText(activity)
  styleInput(pwd_input)
  pwd_input.setHint(T("输入密码"))
  pwd_input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD)
  pwd_input.setTextColor(Color.parseColor(color_text_main))
  if pending_login_password ~= "" then pwd_input.setText(pending_login_password) end
  local lp_reg_pwd = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
  lp_reg_pwd.setMargins(0, dp(20), 0, 0)
  reg_layout.addView(pwd_input, lp_reg_pwd)

  local name_input = EditText(activity)
  styleInput(name_input)
  name_input.setHint(T("输入你的俱乐部游戏昵称"))
  name_input.setTextColor(Color.parseColor(color_text_main))
  local lp_reg_name = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
  lp_reg_name.setMargins(0, dp(20), 0, 0)
  reg_layout.addView(name_input, lp_reg_name)

  local game_id_input = EditText(activity)
  styleInput(game_id_input)
  game_id_input.setHint(T("输入和平精英真实游戏ID"))
  game_id_input.setTextColor(Color.parseColor(color_text_main))
  local lp_gid = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
  lp_gid.setMargins(0, dp(20), 0, dp(40))
  reg_layout.addView(game_id_input, lp_gid)

  local btn_finish = Button(activity)
  btn_finish.setText(T("完成注册"))
  btn_finish.setTextColor(Color.WHITE)
  btn_finish.setBackgroundColor(Color.parseColor(color_qq))
  reg_layout.addView(btn_finish, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130))

  local function doRegister(acc, pwd, name, game_id)
    current_user_name = name
    current_game_id = game_id
    local editor = sp.edit()
    editor.putString("username", current_user_name)
    editor.putString("game_id", current_game_id)
    editor.putString("account", acc)
    editor.putString("password", pwd)
    editor.commit()
    pending_login_account = ""
    pending_login_password = ""
    loadMainUI("home")
  end

  btn_finish.onClick = function()
    local acc = account_input.getText().toString()
    local pwd = pwd_input.getText().toString()
    local name = name_input.getText().toString()
    local game_id = game_id_input.getText().toString()
    if acc == "" or pwd == "" then
      showToast(T("请输入账号和密码"))
      return
    end
    if #pwd < 4 then
      showToast(T("密码至少 4 位"))
      return
    end
    if name == "" or game_id == "" then
      showToast(T("昵称和真实ID不能为空"))
      return
    end

    local saved_acc = sp.getString("account", "")
    if saved_acc ~= "" and saved_acc ~= acc then
      AlertDialog.Builder(activity)
      .setTitle(T("注册新账号"))
      .setMessage(T("本机已有账号，注册会用新账号替换它（订单和 VIP 保留），继续吗？"))
      .setPositiveButton(T("继续"), {
        onClick = function() doRegister(acc, pwd, name, game_id) end
      })
      .setNegativeButton(T("取消"), nil)
      .show()
      return
    end
    doRegister(acc, pwd, name, game_id)
  end
  setContentViewWithSnow(reg_page)
end

-- ==========================================
-- 9.1 忘记密码（本机账号，无服务器）
-- ==========================================
showForgotPasswordScreen = function()
  local saved_acc = sp.getString("account", "")
  local saved_gid = sp.getString("game_id", "")
  if saved_acc == "" then
    showToast(T("还没有注册账号"))
    return
  end

  local box = LinearLayout(activity)
  box.setOrientation(LinearLayout.VERTICAL)
  box.setPadding(dp(22), dp(18), dp(22), dp(8))

  local tip = TextView(activity)
  tip.setText(T("本机账号：") .. saved_acc)
  tip.setTextColor(Color.parseColor(color_text_sub))
  tip.setTextSize(12)
  tip.setPadding(0, 0, 0, dp(14))
  box.addView(tip)

  local gid_input = EditText(activity)
  styleInput(gid_input)
  gid_input.setHint(T("输入绑定的游戏ID用于验证"))
  gid_input.setTextColor(Color.parseColor(color_text_main))
  box.addView(gid_input, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110)))

  local pwd_input = EditText(activity)
  styleInput(pwd_input)
  pwd_input.setHint(T("新密码"))
  pwd_input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD)
  pwd_input.setTextColor(Color.parseColor(color_text_main))
  local lp_pwd = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
  lp_pwd.setMargins(0, dp(16), 0, 0)
  box.addView(pwd_input, lp_pwd)

  local pwd2_input = EditText(activity)
  styleInput(pwd2_input)
  pwd2_input.setHint(T("确认新密码"))
  pwd2_input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD)
  pwd2_input.setTextColor(Color.parseColor(color_text_main))
  local lp_pwd2 = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
  lp_pwd2.setMargins(0, dp(16), 0, 0)
  box.addView(pwd2_input, lp_pwd2)

  AlertDialog.Builder(activity)
  .setTitle(T("忘记密码"))
  .setView(box)
  .setPositiveButton(T("重置密码"), {
    onClick = function()
      local gid = gid_input.getText().toString()
      local pwd = pwd_input.getText().toString()
      local pwd2 = pwd2_input.getText().toString()
      if saved_gid == "" then
        showToast(T("本机账号没有游戏ID，请清空账号重新注册"))
        return
      end
      if gid ~= saved_gid then
        showToast(T("游戏ID不正确"))
        return
      end
      if #pwd < 4 then
        showToast(T("密码至少 4 位"))
        return
      end
      if pwd ~= pwd2 then
        showToast(T("两次密码不一致"))
        return
      end
      sp.edit().putString("password", pwd).commit()
      showToast(T("密码已重置，请重新登录"))
      showLoginScreen()
    end
  })
  .setNeutralButton(T("清空本机账号"), {
    onClick = function()
      AlertDialog.Builder(activity)
      .setTitle(T("清空本机账号"))
      .setMessage(T("清空后本机账号、密码和档案会被删除（订单和 VIP 保留），确定吗？"))
      .setPositiveButton(T("清空"), {
        onClick = function()
          sp.edit()
          .remove("account")
          .remove("password")
          .remove("username")
          .remove("game_id")
          .commit()
          current_user_name = ""
          current_game_id = ""
          pending_login_account = ""
          pending_login_password = ""
          showToast(T("账号已清空，请重新注册"))
          showLoginScreen()
        end
      })
      .setNegativeButton(T("取消"), nil)
      .show()
    end
  })
  .setNegativeButton(T("取消"), nil)
  .show()
end

showLoginScreen = function()
  local login_page = LinearLayout(activity)
  login_page.setOrientation(LinearLayout.VERTICAL)
  login_page.setBackgroundColor(Color.parseColor(color_bg))

  local login_scroll = ScrollView(activity)
  login_scroll.setVerticalScrollBarEnabled(false)
  login_page.addView(login_scroll, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.MATCH_PARENT))

  local login_layout = LinearLayout(activity)
  login_layout.setOrientation(LinearLayout.VERTICAL)
  login_layout.setBackgroundColor(Color.parseColor(color_bg))
  login_layout.setGravity(Gravity.CENTER)
  login_layout.setPadding(80, dp(40), 80, dp(40))
  login_scroll.addView(login_layout, LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

  local login_logo = loadLocalImage("emblem")
  if login_logo ~= nil then
    local iv = ImageView(activity)
    iv.setImageDrawable(login_logo)
    local lp_logo = LinearLayout.LayoutParams(dp(170), dp(119))
    lp_logo.setMargins(0, 0, 0, dp(18))
    login_layout.addView(iv, lp_logo)
  end

  local login_title = TextView(activity)
  login_title.setText("PL CLUB LOGIN")
  login_title.setTextColor(Color.parseColor(color_text_main))
  login_title.setTextSize(28)
  login_title.setTypeface(nil, Typeface.BOLD)
  login_title.setGravity(Gravity.CENTER)
  login_title.setPadding(0, 0, 0, 8)
  login_layout.addView(login_title)

  local login_ny = TextView(activity)
  login_ny.setText("2027 · 新春快乐")
  login_ny.setTextColor(Color.parseColor(color_gold))
  login_ny.setTextSize(13)
  login_ny.setGravity(Gravity.CENTER)
  login_ny.setPadding(0, 0, 0, 48)
  login_layout.addView(login_ny)

  local account_input = EditText(activity)
  styleInput(account_input)
  account_input.setHint(T("输入账号/邮箱"))
  account_input.setTextColor(Color.parseColor(color_text_main))
  login_layout.addView(account_input, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120))

  local pwd_input = EditText(activity)
  styleInput(pwd_input)
  pwd_input.setHint(T("输入密码"))
  pwd_input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD)
  pwd_input.setTextColor(Color.parseColor(color_text_main))
  local lp_pwd = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120)
  lp_pwd.setMargins(0, 30, 0, 60)
  login_layout.addView(pwd_input, lp_pwd)

  local btn_login = Button(activity)
  btn_login.setText(T("登录并继续"))
  btn_login.setTextColor(Color.WHITE)
  btn_login.setBackgroundColor(Color.parseColor(color_qq))
  login_layout.addView(btn_login, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130))

  btn_login.onClick = function()
    local acc = account_input.getText().toString()
    local pwd = pwd_input.getText().toString()
    if acc == "" or pwd == "" then
      showToast(T("请输入账号和密码"))
      return
    end

    local saved_acc = sp.getString("account", "")
    local saved_pwd = sp.getString("password", "")

    -- 第一次使用：拿这组账号密码去完善档案
    if saved_acc == "" or saved_pwd == "" then
      pending_login_account = acc
      pending_login_password = pwd
      showRegisterScreen()
      return
    end

    -- 本机已有账号：必须输入正确才能进入
    if acc ~= saved_acc or pwd ~= saved_pwd then
      showToast(T("账号或密码错误"))
      return
    end

    pending_login_account = acc
    pending_login_password = pwd
    current_user_name = sp.getString("username", "")
    current_game_id = sp.getString("game_id", "")
    if current_user_name ~= "" and current_game_id ~= "" then
      pending_login_account = ""
      pending_login_password = ""
      loadMainUI("home")
     else
      showRegisterScreen()
    end
  end

  local link_row = LinearLayout(activity)
  link_row.setOrientation(LinearLayout.HORIZONTAL)
  link_row.setGravity(Gravity.CENTER)
  local lp_links = LinearLayout.LayoutParams(
  LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
  lp_links.setMargins(0, dp(24), 0, 0)
  login_layout.addView(link_row, lp_links)

  local btn_register = TextView(activity)
  btn_register.setText(T("注册新账号"))
  btn_register.setTextColor(Color.parseColor(color_accent))
  btn_register.setTextSize(14)
  btn_register.setPadding(dp(12), dp(10), dp(12), dp(10))
  link_row.addView(btn_register)
  pressable(btn_register, function()
    pending_login_account = ""
    pending_login_password = ""
    showRegisterScreen()
  end)

  local sep = TextView(activity)
  sep.setText("  ·  ")
  sep.setTextColor(Color.parseColor(color_text_sub))
  sep.setTextSize(14)
  link_row.addView(sep)

  local btn_forgot = TextView(activity)
  btn_forgot.setText(T("忘记密码"))
  btn_forgot.setTextColor(Color.parseColor(color_text_sub))
  btn_forgot.setTextSize(14)
  btn_forgot.setPadding(dp(12), dp(10), dp(12), dp(10))
  link_row.addView(btn_forgot)
  pressable(btn_forgot, function() showForgotPasswordScreen() end)

  setContentViewWithSnow(login_page)
end

-- ==========================================
-- 10. 启动
-- ==========================================
function enterApp()
  playIntroMusic()
  local style = sp.getString("splash_style", "classic")
  if not is_vip then style = "classic" end
  playSplash(style, function()
    if current_user_name ~= "" and current_game_id ~= "" then
      loadMainUI("home")
     else
      showLoginScreen()
    end
  end)
end

if not sp.getBoolean("lang_chosen", false) then
  -- 首次启动：先让用户选语言（带入场动画）
  showLanguageScreen(function() enterApp() end)
 else
  enterApp()
end

-- 退出应用时停止下雪动画，避免后台一直跑
function onDestroy()
  pcall(function() stopSnow() end)
  pcall(function() stopIntroMusic() end)
end
