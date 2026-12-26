-- ==========================================
-- main.lua —— 启动入口：加载 core.lua，构建界面并启动
-- 请与 core.lua 放在同一目录，并让本文件作为项目入口。
-- ==========================================
require "core"

-- ==========================================
-- 6.0 统一的页面头部（标题 + 英文小标 + 可选徽章 + 新春横幅）
-- ==========================================
function pageHeader(parent, title_str, sub_str, right_badge, top_pad)
    local head_box = LinearLayout(activity)
    head_box.setOrientation(LinearLayout.HORIZONTAL)
    head_box.setGravity(Gravity.CENTER_VERTICAL)
    head_box.setPadding(dp(24), dp(top_pad or 16), dp(24), dp(8))
    parent.addView(head_box)

    local head_col = LinearLayout(activity)
    head_col.setOrientation(LinearLayout.VERTICAL)
    head_box.addView(head_col, LinearLayout.LayoutParams(0, -2, 1))

    local title = TextView(activity)
    title.setText(title_str)
    title.setTextColor(Color.parseColor(color_text_main))
    title.setTextSize(22)
    title.setTypeface(nil, Typeface.BOLD)
    head_col.addView(title)

    local sub = TextView(activity)
    sub.setText(sub_str or "")
    sub.setTextColor(Color.parseColor(color_text_sub))
    sub.setTextSize(10)
    trackLetters(sub, 0.1)
    sub.setPadding(0, dp(4), 0, 0)
    head_col.addView(sub)

    if right_badge ~= nil then
        local badge = TextView(activity)
        badge.setText(right_badge)
        badge.setTextColor(Color.parseColor(color_vip))
        badge.setTextSize(11)
        badge.setTypeface(nil, Typeface.BOLD)
        badge.setGravity(Gravity.CENTER)
        badge.setPadding(dp(14), dp(6), dp(14), dp(6))
        badge.setBackgroundDrawable(roundedBg(color_card_inner, 20, color_gold, 1))
        head_box.addView(badge)
    end

    local ny_banner = newYearBanner("❖  2027 · 新春快乐  ❖")
    local lp_ny = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(34))
    lp_ny.setMargins(dp(24), dp(4), dp(24), dp(12))
    parent.addView(ny_banner, lp_ny)
    return head_box
end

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

    -- 邮箱头像优先（登录后从邮箱账户获取）
    local avatar_url = sp.getString("avatar_url", "")
    if avatar_url ~= "" then
        local local_path = downloadAvatar(avatar_url, sp.getString("account", ""))
        if local_path ~= nil then
            sp.edit().putString("avatar_local", local_path).commit()
        end
    end
    local avatar_drawable = nil
    local avatar_local = sp.getString("avatar_local", "")
    if avatar_local ~= "" then
        avatar_drawable = drawableFromFile(avatar_local)
    end
    if avatar_drawable == nil then
        avatar_drawable = loadLocalImage("avatar")
    end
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
    user_welcome.setTextColor(Color.parseColor(isVipValid() and color_vip or color_text_main))
    user_welcome.setTextSize(17)
    user_welcome.setTypeface(nil, Typeface.BOLD)
    name_box.addView(user_welcome)
    local user_sub = TextView(activity)
    user_sub.setText(isVipValid() and "VIP MEMBER · PL CLUB" or "PLAYER · PL CLUB")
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
    pcall(function() hero.setBackgroundDrawable(roundedBg(color_card, 22, color_gold_soft, 1)) end)
    local hero_h = dp(172)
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
    vip_dot.setBackgroundDrawable(ovalBg(isVipValid() and color_vip or color_accent))
    vip_row.addView(vip_dot, LinearLayout.LayoutParams(dp(6), dp(6)))
    local vip_tag = TextView(activity)
    vip_tag.setText(isVipValid() and "  VIP  ACTIVE" or "  MEMBER")
    vip_tag.setTextColor(Color.parseColor(isVipValid() and color_vip or color_accent))
    vip_tag.setTextSize(9)
    trackLetters(vip_tag, 0.1)
    vip_row.addView(vip_tag)
    hero_info.addView(vip_row)

    local tv_status_val = TextView(activity)
    tv_status_val.setText(isVipValid() and T("VIP 会员") or T("普通会员"))
    tv_status_val.setTextColor(Color.WHITE)
    tv_status_val.setTextSize(20)
    tv_status_val.setTypeface(nil, Typeface.BOLD)
    tv_status_val.setPadding(0, dp(4), 0, 0)
    hero_info.addView(tv_status_val)

    local hero_sub = TextView(activity)
    hero_sub.setText(current_user_name ~= "" and (current_user_name .. " · " .. T("欢迎回来")) or T("欢迎回来"))
    hero_sub.setTextColor(Color.parseColor(color_text_sub))
    hero_sub.setTextSize(11)
    hero_sub.setPadding(0, dp(3), 0, 0)
    hero_info.addView(hero_sub)

    -- ---------- 快捷入口（VIP / 客服） ----------
    local quick_row = LinearLayout(activity)
    quick_row.setOrientation(LinearLayout.HORIZONTAL)
    quick_row.setGravity(Gravity.CENTER_VERTICAL)
    local lp_q = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT,
        LinearLayout.LayoutParams.WRAP_CONTENT)
    lp_q.setMargins(0, dp(12), 0, dp(14))
    content.addView(quick_row, lp_q)

    -- 打开游戏
    local cta = FrameLayout(activity)
    cta.setBackgroundDrawable(roundedBg(color_card_inner, 18, color_gold, 1))
    local lp_cta = LinearLayout.LayoutParams(0, dp(56), 1)
    lp_cta.setMargins(0, 0, dp(10), 0)
    quick_row.addView(cta, lp_cta)

    local cta_text = TextView(activity)
    cta_text.setText("▶   " .. T("打开和平精英"))
    cta_text.setTextColor(Color.parseColor(color_accent))
    cta_text.setTextSize(14)
    cta_text.setTypeface(nil, Typeface.BOLD)
    cta_text.setGravity(Gravity.CENTER)
    cta.addView(cta_text, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    -- 会员中心
    local cta_vip = FrameLayout(activity)
    cta_vip.setBackgroundDrawable(roundedBg(color_card, 18, color_gold, 1))
    quick_row.addView(cta_vip, LinearLayout.LayoutParams(dp(112), dp(56)))

    local cta_vip_text = TextView(activity)
    cta_vip_text.setText("★  " .. T("会员中心"))
    cta_vip_text.setTextColor(Color.parseColor(color_vip))
    cta_vip_text.setTextSize(13)
    cta_vip_text.setTypeface(nil, Typeface.BOLD)
    cta_vip_text.setGravity(Gravity.CENTER)
    cta_vip.addView(cta_vip_text, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    pressable(cta_vip, function() loadMainUI("vip") end)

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
        lp_card_item.height = dp(172)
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
        lp_card_item.height = dp(172)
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

    pageHeader(page, T("我的订单"), "PL CLUB · ORDERS",
        isVipValid() and "VIP" or nil, 16)

    local scroll = ScrollView(activity)
    scroll.setVerticalScrollBarEnabled(false)
    page.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

    local content = LinearLayout(activity)
    content.setOrientation(LinearLayout.VERTICAL)
    content.setPadding(dp(24), 0, dp(24), dp(40))
    scroll.addView(content)

    -- 当前筛选状态（"" = 全部）
    local filter_status = ""
    local list_box = LinearLayout(activity)
    list_box.setOrientation(LinearLayout.VERTICAL)
    content.addView(list_box, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local status_colors = {
        pending = color_accent,
        confirmed = "#7FB3FF",
        processing = color_accent,
        done = color_wechat,
        cancelled = "#9A9A9A",
    }

    local function renderList()
        list_box.removeAllViews()
        local orders = parseOrderRecords(order_records)
        local mine = {}
        for i = #orders, 1, -1 do
            if orders[i].user == current_user_name then
                mine[#mine + 1] = orders[i]
            end
        end
        local shown = {}
        for _, o in ipairs(mine) do
            if filter_status == "" or normalizeOrderStatus(o.status) == filter_status then
                shown[#shown + 1] = o
            end
        end

        if #shown == 0 then
            local empty = makeCard(18, color_card)
            list_box.addView(empty, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, dp(170)))
            local empty_box = LinearLayout(activity)
            empty_box.setOrientation(LinearLayout.VERTICAL)
            empty_box.setGravity(Gravity.CENTER)
            empty.addView(empty_box, FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

            local e1 = TextView(activity)
            e1.setText(#mine == 0 and T("暂无订单") or T("没有符合条件的订单"))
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
            return
        end

        for _, order in ipairs(shown) do
            local card = makeCard(18, color_card)
            local lp = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
            lp.setMargins(0, 0, 0, dp(10))
            list_box.addView(card, lp)

            local sid = normalizeOrderStatus(order.status)
            local sc = status_colors[sid] or color_text_sub

            -- 左侧状态色条
            local stripe = TextView(activity)
            stripe.setBackgroundDrawable(roundedBg(sc, 2))
            local lp_stripe = FrameLayout.LayoutParams(dp(4), dp(28))
            lp_stripe.gravity = Gravity.TOP | Gravity.LEFT
            lp_stripe.setMargins(0, dp(16), 0, 0)
            card.addView(stripe, lp_stripe)

            local row = LinearLayout(activity)
            row.setOrientation(LinearLayout.HORIZONTAL)
            row.setPadding(dp(20), dp(14), dp(16), dp(14))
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

            local oid_tv = TextView(activity)
            oid_tv.setText(T("订单号") .. " " .. (order.order_id ~= "" and order.order_id or "—"))
            oid_tv.setTextColor(Color.parseColor("#B08A7A"))
            oid_tv.setTextSize(9)
            oid_tv.setPadding(0, dp(3), 0, 0)
            col.addView(oid_tv)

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

            pressable(card, function() showOrderDetailDialog(order) end)
        end
    end

    -- 状态筛选条
    local filter_row = LinearLayout(activity)
    filter_row.setOrientation(LinearLayout.HORIZONTAL)
    filter_row.setPadding(0, 0, 0, dp(12))
    content.addView(filter_row, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local filter_labels = {
        { id = "", label = T("全部") },
        { id = "pending", label = T("待确认") },
        { id = "confirmed", label = T("已确认") },
        { id = "processing", label = T("进行中") },
        { id = "done", label = T("已完成") },
    }
    local chips = {}
    local function refreshChips()
        for _, c in ipairs(chips) do
            local active = (c.id == filter_status)
            c.view.setTextColor(Color.parseColor(active and color_bg or color_text_sub))
            c.view.setBackgroundDrawable(roundedBg(
                active and color_accent or color_card_inner, 16,
                active and color_accent or color_border_soft, 1))
        end
    end
    for _, f in ipairs(filter_labels) do
        local chip = TextView(activity)
        chip.setText(f.label)
        chip.setTextSize(11)
        chip.setGravity(Gravity.CENTER)
        chip.setPadding(dp(12), dp(6), dp(12), dp(6))
        local lp_c = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp_c.setMargins(0, 0, dp(8), 0)
        filter_row.addView(chip, lp_c)
        chips[#chips + 1] = { view = chip, id = f.id }
        local fid = f.id
        chip.onClick = function()
            filter_status = fid
            refreshChips()
            renderList()
        end
    end
    refreshChips()

    renderList()
    return page
end

-- 6.2 客服页
-- ==========================================
function buildSupportLayout()
    local page = LinearLayout(activity)
    page.setOrientation(LinearLayout.VERTICAL)
    page.setPadding(0, safeTop, 0, 0)

    pageHeader(page, T("客服中心"), "PL CLUB · SUPPORT",
        isVipValid() and "VIP" or nil, 16)

    local scroll = ScrollView(activity)
    scroll.setVerticalScrollBarEnabled(false)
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

    -- 操作按钮行：修改 / 复制 / 打开微信
    local action_row = LinearLayout(activity)
    action_row.setOrientation(LinearLayout.HORIZONTAL)
    action_row.setPadding(0, dp(12), 0, 0)
    contact_box.addView(action_row, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    local function miniButton(label, primary, onClick)
        local b = TextView(activity)
        b.setText(label)
        b.setTextColor(Color.parseColor(primary and color_bg or color_text_main))
        b.setTextSize(12)
        b.setTypeface(nil, Typeface.BOLD)
        b.setGravity(Gravity.CENTER)
        b.setPadding(dp(10), dp(9), dp(10), dp(9))
        b.setBackgroundDrawable(roundedBg(primary and color_accent or color_card_inner, 16,
            primary and nil or color_border_soft, 1))
        local lp = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1)
        lp.setMargins(0, 0, dp(8), 0)
        action_row.addView(b, lp)
        pressable(b, onClick)
        return b
    end

    local btn_edit_contact = miniButton(T("修改联系方式"), true, function()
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

    miniButton(T("复制"), false, function()
        if saved_contact == "" then
            showToast(T("未填写"))
            return
        end
        local ok = pcall(function()
            local cm = activity.getSystemService(Context.CLIPBOARD_SERVICE)
            local clip = ClipData.newPlainText("contact", saved_contact)
            cm.setPrimaryClip(clip)
        end)
        showToast(ok and T("已复制") or T("未填写"))
    end)

    miniButton(T("打开微信"), false, function()
        local ok = pcall(function()
            local intent = Intent()
            intent.setComponent(ComponentName("com.tencent.mm", "com.tencent.mm.ui.LauncherUI"))
            activity.startActivity(intent)
        end)
        if not ok then showToast(T("未检测到微信")) end
    end)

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
        T("如有问题，可在「客服」中联系管理员处理。"),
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

    -- 意见反馈
    local feedback_box = sectionCard(T("意见反馈"))
    local fb_count = 0
    local fb_records = parseFeedbackRecords(sp.getString("feedback_records", ""))
    fb_count = #fb_records

    local fb_hint = TextView(activity)
    fb_hint.setText(fb_count > 0 and (T("反馈记录") .. " · " .. fb_count)
        or T("请把您的建议或遇到的问题告诉我们"))
    fb_hint.setTextColor(Color.parseColor(color_text_sub))
    fb_hint.setTextSize(11)
    fb_hint.setPadding(0, 0, 0, dp(10))
    feedback_box.addView(fb_hint)

    local fb_btn = TextView(activity)
    fb_btn.setText(T("写下反馈"))
    fb_btn.setTextColor(Color.parseColor(color_bg))
    fb_btn.setTextSize(12)
    fb_btn.setTypeface(nil, Typeface.BOLD)
    fb_btn.setGravity(Gravity.CENTER)
    fb_btn.setPadding(dp(14), dp(10), dp(14), dp(10))
    fb_btn.setBackgroundDrawable(roundedBg(color_accent, 16))
    local lp_fb = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    feedback_box.addView(fb_btn, lp_fb)

    pressable(fb_btn, function() showFeedbackDialog(fb_records) end)

    if fb_count > 0 then
        for i = #fb_records, 1, -1 do
            local rec = fb_records[i]
            local item = TextView(activity)
            item.setText(rec.time .. "  " .. rec.content)
            item.setTextColor(Color.parseColor(color_text_main))
            item.setTextSize(11)
            item.setPadding(0, dp(8), 0, 0)
            item.setMaxLines(3)
            feedback_box.addView(item)
        end
    end

    -- 快捷按钮（统一圆角卡片风格）
    local function actionButton(text_str, bg_str, text_color, icon, onClick)
        local btn = LinearLayout(activity)
        btn.setOrientation(LinearLayout.HORIZONTAL)
        btn.setGravity(Gravity.CENTER_VERTICAL)
        btn.setBackgroundDrawable(roundedBg(bg_str, 16, text_color, 1))
        btn.setPadding(dp(16), 0, dp(16), 0)
        local lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(52))
        lp.setMargins(0, dp(10), 0, 0)
        content.addView(btn, lp)

        local ic = TextView(activity)
        ic.setText(icon)
        ic.setTextColor(Color.parseColor(text_color))
        ic.setTextSize(16)
        ic.setGravity(Gravity.CENTER)
        ic.setBackgroundDrawable(ovalBg(color_card_inner))
        btn.addView(ic, LinearLayout.LayoutParams(dp(30), dp(30)))

        local tv = TextView(activity)
        tv.setText(text_str)
        tv.setTextColor(Color.parseColor(text_color))
        tv.setTextSize(15)
        tv.setTypeface(nil, Typeface.BOLD)
        tv.setPadding(dp(12), 0, 0, 0)
        btn.addView(tv, LinearLayout.LayoutParams(0, -2, 1))

        local arrow = TextView(activity)
        arrow.setText("›")
        arrow.setTextColor(Color.parseColor(text_color))
        arrow.setTextSize(20)
        btn.addView(arrow)

        pressable(btn, onClick)
        return btn
    end

    actionButton(T("查看订单"), color_card, color_text_main, "▤", function()
        loadMainUI("orders")
    end)

    actionButton(T("打开微信"), color_card, "#8FE3A6", "✉", function()
        local ok = pcall(function()
            local intent = Intent()
            intent.setComponent(ComponentName("com.tencent.mm", "com.tencent.mm.ui.LauncherUI"))
            activity.startActivity(intent)
        end)
        if not ok then showToast(T("未检测到微信")) end
    end)

    return page
end

-- ==========================================
-- 6.3 会员页
-- ==========================================
function buildVipLayout()
    local page = LinearLayout(activity)
    page.setOrientation(LinearLayout.VERTICAL)
    page.setPadding(0, safeTop, 0, 0)

    pageHeader(page, T("会员中心"), "PL CLUB · VIP MEMBERSHIP",
        isVipValid() and "VIP" or "FREE", 16)

    local scroll = ScrollView(activity)
    scroll.setVerticalScrollBarEnabled(false)
    page.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

    local content = LinearLayout(activity)
    content.setOrientation(LinearLayout.VERTICAL)
    content.setPadding(dp(24), 0, dp(24), dp(40))
    scroll.addView(content)

    -- ========== 会员状态卡（渐变底 + 左侧信息 + 右侧大按钮） ==========
    local status_card = FrameLayout(activity)
    status_card.setClipToOutline(true)
    pcall(function() status_card.setBackgroundDrawable(roundedBg(color_card, 20, color_gold_soft, 1)) end)
    local lp_cards = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(188))
    lp_cards.setMargins(0, 0, 0, dp(4))
    content.addView(status_card, lp_cards)

    local card_bg = gradientView(
        { 255, 92, 16, 24 },
        { 255, 43, 6, 10 })
    status_card.addView(card_bg, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    -- 右上角金色光晕
    local card_glow = View(activity)
    local cgd = GradientDrawable()
    cgd.setShape(GradientDrawable.OVAL)
    cgd.setGradientType(GradientDrawable.RADIAL_GRADIENT)
    cgd.setColors({ Color.parseColor("#55F4C95D"), Color.parseColor("#00F4C95D") })
    cgd.setGradientRadius(dp(160))
    card_glow.setBackgroundDrawable(cgd)
    local lp_glow = FrameLayout.LayoutParams(dp(260), dp(260), Gravity.TOP | Gravity.RIGHT)
    lp_glow.setMargins(0, -dp(90), -dp(70), 0)
    status_card.addView(card_glow, lp_glow)

    local status_row = LinearLayout(activity)
    status_row.setOrientation(LinearLayout.HORIZONTAL)
    status_row.setGravity(Gravity.CENTER_VERTICAL)
    status_row.setPadding(dp(20), 0, dp(20), 0)
    status_card.addView(status_row, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

    local status_col = LinearLayout(activity)
    status_col.setOrientation(LinearLayout.VERTICAL)
    status_row.addView(status_col, LinearLayout.LayoutParams(0, -2, 1))

    local status_tag = TextView(activity)
    status_tag.setText(isVipValid() and "VIP MEMBER" or "FREE MEMBER")
    status_tag.setTextColor(Color.parseColor(isVipValid() and color_vip or color_gold_soft))
    status_tag.setTextSize(10)
    trackLetters(status_tag, 0.12)
    status_col.addView(status_tag)

    local status_name = TextView(activity)
    status_name.setText(isVipValid() and T("您已是 VIP") or T("普通用户"))
    status_name.setTextColor(Color.parseColor(isVipValid() and color_vip or color_text_main))
    status_name.setTextSize(28)
    status_name.setTypeface(nil, Typeface.BOLD)
    status_name.setPadding(0, dp(6), 0, dp(4))
    status_col.addView(status_name)

    local status_hint = TextView(activity)
    status_hint.setText(isVipValid() and vipExpireText() or T("激活后解锁全部专属特权"))
    status_hint.setTextColor(Color.parseColor(color_text_sub))
    status_hint.setTextSize(12)
    status_col.addView(status_hint)

    local btn_activate = TextView(activity)
    btn_activate.setText(isVipValid() and T("已激活") or T("立即激活"))
    btn_activate.setTextColor(Color.parseColor(color_bg))
    btn_activate.setTextSize(14)
    btn_activate.setTypeface(nil, Typeface.BOLD)
    btn_activate.setGravity(Gravity.CENTER)
    btn_activate.setPadding(dp(22), dp(13), dp(22), dp(13))
    btn_activate.setBackgroundDrawable(roundedBg(isVipValid() and color_card_inner or color_vip, 24,
        isVipValid() and color_gold or nil, 1))
    if isVipValid() then btn_activate.setTextColor(Color.parseColor(color_vip)) end
    status_row.addView(btn_activate)

    pressable(btn_activate, function()
        if isVipValid() then
            showToast(T("您已经是 VIP 会员了！"))
            return
        end
        promptVipActivation(function() loadMainUI("vip") end)
    end)

    -- ========== 会员方案 ==========
    local plan_title = TextView(activity)
    plan_title.setText(T("会员方案"))
    plan_title.setTextColor(Color.parseColor(color_text_main))
    plan_title.setTextSize(16)
    plan_title.setTypeface(nil, Typeface.BOLD)
    plan_title.setPadding(0, dp(20), 0, dp(10))
    content.addView(plan_title)

    local plans = {
        { key = "PLNB", name = T("30 天"), days = 30, price = "面议", desc = T("30 天体验") },
        { key = "HGSM", name = T("永久"), days = 0, price = "面议", desc = T("永久有效") },
    }
    local plan_row = LinearLayout(activity)
    plan_row.setOrientation(LinearLayout.HORIZONTAL)
    content.addView(plan_row, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    for idx, plan in ipairs(plans) do
        local card = LinearLayout(activity)
        card.setOrientation(LinearLayout.VERTICAL)
        card.setGravity(Gravity.CENTER)
        card.setBackgroundDrawable(roundedBg(color_card, 16, color_gold, 1))
        card.setPadding(dp(12), dp(14), dp(12), dp(14))
        local lp_plan = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1)
        lp_plan.setMargins(0, 0, idx == 1 and dp(10) or 0, 0)
        plan_row.addView(card, lp_plan)

        local p_name = TextView(activity)
        p_name.setText(plan.name)
        p_name.setTextColor(Color.parseColor(color_vip))
        p_name.setTextSize(18)
        p_name.setTypeface(nil, Typeface.BOLD)
        card.addView(p_name)

        local p_desc = TextView(activity)
        p_desc.setText(plan.desc)
        p_desc.setTextColor(Color.parseColor(color_text_sub))
        p_desc.setTextSize(11)
        p_desc.setPadding(0, dp(4), 0, dp(8))
        card.addView(p_desc)

        local p_btn = TextView(activity)
        p_btn.setText(T("立即开通"))
        p_btn.setTextColor(Color.parseColor(color_bg))
        p_btn.setTextSize(12)
        p_btn.setTypeface(nil, Typeface.BOLD)
        p_btn.setGravity(Gravity.CENTER)
        p_btn.setPadding(dp(16), dp(8), dp(16), dp(8))
        p_btn.setBackgroundDrawable(roundedBg(color_vip, 18))
        card.addView(p_btn)

        pressable(p_btn, function()
            if isVipValid() and plan.days == 0 then
                showToast(T("您已经是 VIP 会员了！"))
                return
            end
            promptVipActivation(function() loadMainUI("vip") end)
        end)

        -- 每个方案卡上加一个「PL卡密」入口
        local p_keypage = TextView(activity)
        p_keypage.setText("PL卡密")
        p_keypage.setTextColor(Color.parseColor(color_text_sub))
        p_keypage.setTextSize(11)
        p_keypage.setGravity(Gravity.CENTER)
        p_keypage.setPadding(0, dp(8), 0, 0)
        card.addView(p_keypage)
        pressable(p_keypage, function() showPlKeyScreen() end)
    end

    -- ========== 卡密记录入口 ==========
    local key_row = LinearLayout(activity)
    key_row.setOrientation(LinearLayout.HORIZONTAL)
    key_row.setGravity(Gravity.CENTER_VERTICAL)
    key_row.setBackgroundDrawable(roundedBg(color_card_inner, 14, color_border_soft, 1))
    key_row.setPadding(dp(16), dp(13), dp(14), dp(13))
    local lp_key = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
    lp_key.setMargins(0, dp(12), 0, 0)
    content.addView(key_row, lp_key)

    local key_ic = TextView(activity)
    key_ic.setText("⌘")
    key_ic.setTextColor(Color.parseColor(color_accent))
    key_ic.setTextSize(18)
    key_ic.setGravity(Gravity.CENTER)
    key_row.addView(key_ic, LinearLayout.LayoutParams(dp(36), dp(36)))

    local key_tv = TextView(activity)
    key_tv.setText(T("我的卡密"))
    key_tv.setTextColor(Color.parseColor(color_text_main))
    key_tv.setTextSize(14)
    key_tv.setTypeface(nil, Typeface.BOLD)
    key_tv.setPadding(dp(12), 0, 0, 0)
    key_row.addView(key_tv, LinearLayout.LayoutParams(0, -2, 1))

    local key_arrow = TextView(activity)
    key_arrow.setText("›")
    key_arrow.setTextColor(Color.parseColor(color_text_sub))
    key_arrow.setTextSize(20)
    key_row.addView(key_arrow)
    pressable(key_row, function() showKeyRecordsDialog() end)

    -- 会员权益
    local benefit_title = TextView(activity)
    benefit_title.setText(T("会员权益"))
    benefit_title.setTextColor(Color.parseColor(color_text_main))
    benefit_title.setTextSize(16)
    benefit_title.setTypeface(nil, Typeface.BOLD)
    benefit_title.setPadding(0, dp(22), 0, dp(12))
    content.addView(benefit_title)

    -- 权益卡片用统一样式：左侧图标 + 标题/说明 + 右侧锁/箭头
    local function padText(s, color, size, bold)
        local tv = TextView(activity)
        tv.setText(s)
        tv.setTextColor(Color.parseColor(color))
        tv.setTextSize(size)
        if bold then tv.setTypeface(nil, Typeface.BOLD) end
        return tv
    end

    local function benefitRow(emoji, label, sub, available, onClick)
        local row = LinearLayout(activity)
        row.setOrientation(LinearLayout.HORIZONTAL)
        row.setGravity(Gravity.CENTER_VERTICAL)
        row.setBackgroundDrawable(roundedBg(color_card, 16, available and color_gold or color_border_soft, 1))
        row.setPadding(dp(16), dp(15), dp(14), dp(15))
        local lp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp.setMargins(0, 0, 0, dp(10))
        content.addView(row, lp)

        local box = TextView(activity)
        box.setText(emoji)
        box.setTextSize(22)
        box.setGravity(Gravity.CENTER)
        box.setBackgroundDrawable(ovalBg(color_card_inner))
        row.addView(box, LinearLayout.LayoutParams(dp(44), dp(44)))

        local col = LinearLayout(activity)
        col.setOrientation(LinearLayout.VERTICAL)
        col.setPadding(dp(14), 0, dp(8), 0)
        row.addView(col, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1))

        col.addView(padText(label, color_text_main, 15, true))

        local sv = padText(sub, color_text_sub, 11)
        sv.setPadding(0, dp(4), 0, 0)
        col.addView(sv)

        local arrow = TextView(activity)
        arrow.setText(available and "›" or "未解锁")
        arrow.setTextColor(Color.parseColor(available and color_accent or color_text_sub))
        arrow.setTextSize(available and 22 or 10)
        arrow.setGravity(Gravity.CENTER)
        if not available then
            arrow.setPadding(dp(10), dp(4), dp(10), dp(4))
            arrow.setBackgroundDrawable(roundedBg(color_card_inner, 20, color_border_soft, 1))
        end
        row.addView(arrow)

        pressable(row, onClick)
        return row
    end

    benefitRow("✦", T("专属开屏动画"), isVipValid() and T("选择开屏动画") or T("开通 VIP 解锁 5 款酷炫开屏动画"), isVipValid(), function()
        if not isVipValid() then
            promptVipActivation(function() loadMainUI("vip") end)
            return
        end
        showSplashPicker()
    end)

    benefitRow("◈", T("全屏恶搞特效"), isVipValid() and T("点击开启") or T("开通 VIP 解锁 5 款酷炫开屏动画"), isVipValid(), function()
        if not isVipValid() then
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

    -- 提示卡：卡密在哪里获取（减少用户困惑）
    local helper = LinearLayout(activity)
    helper.setOrientation(LinearLayout.VERTICAL)
    helper.setBackgroundDrawable(roundedBg(color_card_inner, 14, color_border_soft, 1))
    helper.setPadding(dp(16), dp(14), dp(16), dp(14))
    content.addView(helper, LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

    helper.addView(padText(T("如何获取 VIP？"), color_gold_soft, 13, true))

    local helper_body = padText(T("联系俱乐部客服领取卡密，激活后即可解锁全部专属权益。"), color_text_sub, 11)
    helper_body.setPadding(0, dp(6), 0, 0)
    helper_body.setLineSpacing(dp(2), 1.15)
    helper.addView(helper_body)

    return page
end

function buildSettingsLayout()
    local set_layout = LinearLayout(activity)
    set_layout.setOrientation(LinearLayout.VERTICAL)
    set_layout.setBackgroundColor(Color.TRANSPARENT)
    set_layout.setPadding(0, safeTop, 0, 0)

    pageHeader(set_layout, T("设置"), "PL CLUB · " .. (isVipValid() and "VIP MEMBER" or "MEMBER"),
        isVipValid() and "VIP" or nil, 16)

    local scroll = ScrollView(activity)
    scroll.setVerticalScrollBarEnabled(false)
    set_layout.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1))

    local content = LinearLayout(activity)
    content.setOrientation(LinearLayout.VERTICAL)
    content.setPadding(dp(24), 0, dp(24), dp(40))
    scroll.addView(content)

    -- 设置行：左侧圆形图标 + 标题 + 说明，右侧箭头
    local function createSettingRow(title_str, sub_str, emoji, onClick)
        local row = LinearLayout(activity)
        row.setOrientation(LinearLayout.HORIZONTAL)
        row.setGravity(Gravity.CENTER_VERTICAL)
        row.setBackgroundDrawable(roundedBg(color_card, 16, color_border_soft, 1))
        row.setPadding(dp(14), dp(13), dp(14), dp(13))
        local lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        lp.setMargins(0, 0, 0, dp(10))
        content.addView(row, lp)

        local box = TextView(activity)
        box.setText(emoji or "•")
        box.setTextSize(18)
        box.setTextColor(Color.parseColor(color_accent))
        box.setGravity(Gravity.CENTER)
        box.setBackgroundDrawable(ovalBg(color_card_inner))
        row.addView(box, LinearLayout.LayoutParams(dp(40), dp(40)))

        local col = LinearLayout(activity)
        col.setOrientation(LinearLayout.VERTICAL)
        col.setPadding(dp(13), 0, dp(8), 0)
        row.addView(col, LinearLayout.LayoutParams(0, -2, 1))

        local tv = TextView(activity)
        tv.setText(title_str)
        tv.setTextColor(Color.parseColor(color_text_main))
        tv.setTextSize(15)
        tv.setTypeface(nil, Typeface.BOLD)
        col.addView(tv)

        if sub_str ~= nil and sub_str ~= "" then
            local sv = TextView(activity)
            sv.setText(sub_str)
            sv.setTextColor(Color.parseColor(color_text_sub))
            sv.setTextSize(11)
            sv.setPadding(0, dp(3), 0, 0)
            col.addView(sv)
        end

        local arrow = TextView(activity)
        arrow.setText("›")
        arrow.setTextColor(Color.parseColor(color_text_sub))
        arrow.setTextSize(22)
        row.addView(arrow)

        pressable(row, onClick)
        return row
    end

    createSettingRow(T("点击更换头像"), T("点击循环切换俱乐部头像"), "◉", function()
        current_avatar_index = current_avatar_index + 1
        sp.edit().putInt("avatar", current_avatar_index).commit()
        loadMainUI("settings")
    end)

    createSettingRow(T("更改俱乐部名称"), T("当前：") .. (current_user_name ~= "" and current_user_name or T("未设置")), "✎", function()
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

    createSettingRow(T("修改和平精英真实ID"), T("当前：") .. (current_game_id ~= "" and current_game_id or T("未绑定")), "◎", function()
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
    createSettingRow(T("语言") .. " · " .. (LANG_LABEL[lang] or "中文"), T("中文 / English / 日本語"), "文", function()
        showLanguageScreen(function() loadMainUI("settings") end)
    end)

    createSettingRow(T("屏幕下雪") .. " · " .. (snowEnabled and T("已开启") or T("已关闭")),
        snowEnabled and T("点击关闭") or T("点击开启"), "❄", function()
        snowEnabled = not snowEnabled
        sp.edit().putBoolean("snow_enabled", snowEnabled).commit()
        loadMainUI("settings")
    end)

    -- 图片资源诊断
    createSettingRow(T("图片资源检测"), T("检查图片加载路径"), "▤", function()
        AlertDialog.Builder(activity)
            .setTitle(T("图片资源检测"))
            .setMessage(imageDiagnostics())
            .setPositiveButton(T("我知道了"), nil).show()
    end)

    createSettingRow("VIP购买", "打开卡密购买页面", "♛", function()
        openLocalHtml("pl-key-page.html")
    end)

    createSettingRow("检查更新", "查看最新版本 / 下载页", "⇪", function()
        checkUpdate()
    end)

    createSettingRow(T("关于应用"), T("PL 电竞俱乐部 · v4.6.19"), "ⓘ", function()
        AlertDialog.Builder(activity)
            .setTitle(T("关于应用"))
            .setMessage(T("应用名称：PL 电竞俱乐部\n\n开发者：huangzu\n\n版本号：v4.6.19"))
            .setPositiveButton(T("我知道了"), nil).show()
    end)

    createSettingRow(T("管理员模式"), T("仅管理员可用"), "⚙", function()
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

    local logout_btn = TextView(activity)
    logout_btn.setText(T("退出登录"))
    logout_btn.setTextColor(Color.parseColor("#FF9B8C"))
    logout_btn.setTextSize(15)
    logout_btn.setGravity(Gravity.CENTER)
    logout_btn.setBackgroundDrawable(roundedBg(color_card, 16, color_red, 1))
    local lp_logout = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(50))
    lp_logout.setMargins(dp(0), dp(6), dp(0), dp(0))
    content.addView(logout_btn, lp_logout)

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
    -- 透明底，露出外层 wrapper 的春联红渐变背景（原来这里会盖成纯黑）
    root_layout.setBackgroundColor(Color.TRANSPARENT)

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
    local tab_desc = { T("首页"), T("订单"), T("客服"), T("会员"), T("我的") }
    local current_index = key_index[current_tab] or 1

    local inset = dp(7)
    local ind_size = dp(50)
    local indicator = FrameLayout(activity)
    local ind_bg = GradientDrawable()
    ind_bg.setShape(GradientDrawable.OVAL)
    ind_bg.setOrientation(GradientDrawable.Orientation.TOP_BOTTOM)
    -- 选中态：亮白 → 淡金，和页面红金配色统一
    ind_bg.setColors({ Color.parseColor("#FFFFF3D6"), Color.parseColor("#FFF4C95D") })
    ind_bg.setStroke(dp(1), Color.parseColor("#CCFFFFFF"))
    indicator.setBackgroundDrawable(ind_bg)
    -- 不用 elevation：Android 5+ 的 elevation 会把 View 提升到上层，
    -- 选中指示器会盖住同层后加入的 tab_bar，导致图标被挡住。
    local lp_ind = FrameLayout.LayoutParams(ind_size, ind_size)
    lp_ind.topMargin = math.floor((track_h - ind_size) / 2)
    lp_ind.gravity = Gravity.TOP | Gravity.LEFT
    track.addView(indicator, lp_ind)

    local tab_bar = LinearLayout(activity)
    tab_bar.setOrientation(LinearLayout.HORIZONTAL)
    track.addView(tab_bar, FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    -- 确保 tab_bar 在指示器之上绘制，图标始终可见
    pcall(function() tab_bar.setTranslationZ(dp(10)) end)

    local icons = {}
    for i, tab in ipairs(tabs) do
        local cell = FrameLayout(activity)
        tab_bar.addView(cell, LinearLayout.LayoutParams(
            0, LinearLayout.LayoutParams.MATCH_PARENT, 1))
        -- 无障碍标签：读屏和测试都能识别每个导航格（图标是 Canvas 位图，没有文字）
        pcall(function() cell.setContentDescription(tab_desc[i] or tab.key) end)
        pcall(function() cell.setTag(tab.key) end)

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
        local tab_w = tab_bar.getWidth()
        if tab_w > 0 then
            -- 直接按图标格子的真实位置算，保证指示器始终对准图标
            local cell_w = tab_w / #tabs
            return (index - 1) * cell_w + (cell_w - ind_size) / 2
        end
        local cell_w = (w - inset * 2) / #tabs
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

    -- 兜底：极端情况下 post 早于测量，再补一次定位（用真实宽度算）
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


-- 登录验证码已验证通过（补档案时不再重复验证）
login_verified = false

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
    pwd_input.setHint("输入邮箱验证码")
    pwd_input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD)
    pwd_input.setTextColor(Color.parseColor(color_text_main))
    if pending_login_password ~= "" then pwd_input.setText(pending_login_password) end
    local lp_reg_pwd = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
    lp_reg_pwd.setMargins(0, dp(20), 0, 0)
    reg_layout.addView(pwd_input, lp_reg_pwd)

    -- 邮箱验证码：输入框 + 发送按钮
    local code_row = LinearLayout(activity)
    code_row.setOrientation(LinearLayout.HORIZONTAL)
    local lp_code_row = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, dp(110))
    lp_code_row.setMargins(0, dp(20), 0, 0)
    reg_layout.addView(code_row, lp_code_row)

    local code_input = EditText(activity)
    styleInput(code_input)
    code_input.setHint("邮箱验证码")
    code_input.setTextColor(Color.parseColor(color_text_main))
    code_input.setInputType(InputType.TYPE_CLASS_NUMBER)
    code_row.addView(code_input, LinearLayout.LayoutParams(0, dp(110), 1))

    local btn_sendcode = Button(activity)
    btn_sendcode.setText("获取验证码")
    btn_sendcode.setTextColor(Color.WHITE)
    btn_sendcode.setBackgroundColor(Color.parseColor(color_qq))
    btn_sendcode.setTextSize(13)
    local lp_send = LinearLayout.LayoutParams(dp(120), dp(110))
    lp_send.setMargins(dp(10), 0, 0, 0)
    code_row.addView(btn_sendcode, lp_send)

    -- 发送验证码（60 秒冷却）
    local countdown = 0
    local function startCountdown()
        countdown = 60
        btn_sendcode.setEnabled(false)
        btn_sendcode.setText("60s")
        local function tick()
            countdown = countdown - 1
            if countdown <= 0 then
                btn_sendcode.setEnabled(true)
                btn_sendcode.setText("获取验证码")
                return
            end
            btn_sendcode.setText(countdown .. "s")
            Handler().postDelayed(Runnable({run = tick}), 1000)
        end
        Handler().postDelayed(Runnable({run = tick}), 1000)
    end

    btn_sendcode.onClick = function()
        local acc = account_input.getText().toString():trim()
        if not acc:find("@") then
            showToast("请输入邮箱账号")
            return
        end
        showToast("发送中…")
        sendEmailCode(acc, "login", function(ok, json)
            if ok then
                local dev = jsonGetString(json, "devCode")
                if dev ~= "" and dev ~= nil then
                    -- 未配置邮件服务时，验证码直接返回
                    showToast("验证码：" .. dev)
                    code_input.setText(dev)
                else
                    showToast("验证码已发送到邮箱")
                end
                startCountdown()
            else
                showToast("发送失败，请稍后再试")
            end
        end)
    end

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
        -- 已经通过登录验证码验证过：直接保存档案，不再重复验证
        if login_verified then
            local avatar = avatarUrlForEmail(acc)
            current_user_name = name
            current_game_id = game_id
            local editor = sp.edit()
            editor.putString("username", current_user_name)
            editor.putString("game_id", current_game_id)
            editor.putString("account", acc)
            editor.putString("password", pwd)
            editor.putString("avatar_url", avatar)
            editor.commit()
            pending_login_account = ""
            pending_login_password = ""
            login_verified = false
            loadMainUI("home")
            return
        end
        local code = code_input.getText().toString():trim()
        if code == "" then
            showToast("请输入邮箱验证码")
            return
        end
        showToast("验证中…")
        httpPostJson(KEY_SERVER .. "/api/verify",
            '{"email":"' .. acc:gsub('"', '\\"') .. '","code":"' .. code:gsub('"', '\\"') .. '"}',
            function(ok)
                if not ok then
                    showToast("验证码不正确或已过期")
                    return
                end
                local avatar = avatarUrlForEmail(acc)
                current_user_name = name
                current_game_id = game_id
                local editor = sp.edit()
                editor.putString("username", current_user_name)
                editor.putString("game_id", current_game_id)
                editor.putString("account", acc)
                editor.putString("password", pwd)
                editor.putString("avatar_url", avatar)
                editor.commit()
                pending_login_account = ""
                pending_login_password = ""
                loadMainUI("home")
            end)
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
        if not acc:find("@") then
            showToast("请输入邮箱账号")
            return
        end
        if not login_verified and #pwd < 6 then
            showToast("密码至少 6 位")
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
    account_input.setHint("请输入邮箱")
    account_input.setTextColor(Color.parseColor(color_text_main))
    login_layout.addView(account_input, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120))

    -- 验证码输入 + 获取验证码按钮
    local code_row = LinearLayout(activity)
    code_row.setOrientation(LinearLayout.HORIZONTAL)
    local lp_code_row = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120)
    lp_code_row.setMargins(0, 30, 0, 60)
    login_layout.addView(code_row, lp_code_row)

    local pwd_input = EditText(activity)
    styleInput(pwd_input)
    pwd_input.setHint("输入邮箱验证码")
    pwd_input.setInputType(InputType.TYPE_CLASS_NUMBER)
    pwd_input.setTextColor(Color.parseColor(color_text_main))
    code_row.addView(pwd_input, LinearLayout.LayoutParams(0, 120, 1))

    local btn_getcode = Button(activity)
    btn_getcode.setText("获取验证码")
    btn_getcode.setTextColor(Color.WHITE)
    btn_getcode.setBackgroundColor(Color.parseColor(color_qq))
    btn_getcode.setTextSize(13)
    local lp_get = LinearLayout.LayoutParams(dp(120), 120)
    lp_get.setMargins(dp(10), 0, 0, 0)
    code_row.addView(btn_getcode, lp_get)

    local login_cd = 0
    local function loginCountdown()
        login_cd = 60
        btn_getcode.setEnabled(false)
        btn_getcode.setText("60s")
        local function tick()
            login_cd = login_cd - 1
            if login_cd <= 0 then
                btn_getcode.setEnabled(true)
                btn_getcode.setText("获取验证码")
                return
            end
            btn_getcode.setText(login_cd .. "s")
            Handler().postDelayed(Runnable({run = tick}), 1000)
        end
        Handler().postDelayed(Runnable({run = tick}), 1000)
    end

    btn_getcode.onClick = function()
        local acc = account_input.getText().toString():trim()
        if not acc:find("@") then
            showToast("请输入邮箱账号")
            return
        end
        showToast("发送中…")
        sendEmailCode(acc, "login", function(ok, json)
            if ok then
                local dev = jsonGetString(json, "devCode")
                if dev ~= "" and dev ~= nil then
                    showToast("验证码：" .. dev)
                    pwd_input.setText(dev)
                else
                    showToast("验证码已发送到邮箱")
                end
                loginCountdown()
            else
                showToast("发送失败，请稍后再试")
            end
        end)
    end

    local btn_login = Button(activity)
    btn_login.setText(T("登录并继续"))
    btn_login.setTextColor(Color.WHITE)
    btn_login.setBackgroundColor(Color.parseColor(color_qq))
    login_layout.addView(btn_login, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 130))

    btn_login.onClick = function()
        local acc = account_input.getText().toString():trim()
        local code = pwd_input.getText().toString():trim()
        if acc == "" or code == "" then
            showToast("请输入邮箱和验证码")
            return
        end
        if not acc:find("@") then
            showToast("请输入邮箱账号")
            return
        end
        showToast("验证中…")
        btn_login.setEnabled(false)
        httpPostJson(KEY_SERVER .. "/api/verify",
            '{"email":"' .. acc:gsub('"', '\\"') .. '","code":"' .. code:gsub('"', '\\"') .. '"}',
            function(ok)
                btn_login.setEnabled(true)
                if ok then
                    local avatar = avatarUrlForEmail(acc)
                    sp.edit()
                        .putString("account", acc)
                        .putString("password", code)
                        .putString("avatar_url", avatar)
                        .commit()
                    current_user_name = sp.getString("username", "")
                    current_game_id = sp.getString("game_id", "")
                    login_verified = true
                    pending_login_account = acc
                    pending_login_password = code
                    if current_user_name ~= "" and current_game_id ~= "" then
                        pending_login_account = ""
                        pending_login_password = ""
                        loadMainUI("home")
                    else
                        showRegisterScreen()
                    end
                else
                    showToast("验证码不正确或已过期")
                end
            end)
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
-- ==========================================
-- 10.0 启动入口页：PL 卡密
-- ==========================================
PL_DOWNLOAD_URL = "https://huangzu666.cc.cd"

function showPlKeyScreen()
    local page = LinearLayout(activity)
    page.setOrientation(LinearLayout.VERTICAL)
    page.setBackgroundColor(Color.parseColor(color_bg))
    page.setGravity(Gravity.CENTER)
    page.setPadding(dp(26), dp(40), dp(26), dp(40))

    -- 大标题
    local title = TextView(activity)
    title.setText("PL卡密")
    title.setTextColor(Color.parseColor(color_text_main))
    title.setTextSize(46)
    title.setTypeface(nil, Typeface.BOLD)
    title.setGravity(Gravity.CENTER)
    title.setLetterSpacing(0.12)
    page.addView(title)

    local sub = TextView(activity)
    sub.setText("PL CLUB · 卡密验证")
    sub.setTextColor(Color.parseColor(color_text_sub))
    sub.setTextSize(12)
    sub.setGravity(Gravity.CENTER)
    sub.setLetterSpacing(0.2)
    sub.setPadding(0, dp(6), 0, dp(30))
    page.addView(sub)

    -- 按钮：购买卡密
    local btn_buy = TextView(activity)
    btn_buy.setText("购买卡密")
    btn_buy.setTextColor(Color.parseColor(color_bg))
    btn_buy.setTextSize(17)
    btn_buy.setTypeface(nil, Typeface.BOLD)
    btn_buy.setGravity(Gravity.CENTER)
    btn_buy.setBackgroundDrawable(roundedBg(color_vip, 26))
    local lp1 = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(54))
    lp1.setMargins(0, 0, 0, dp(14))
    page.addView(btn_buy, lp1)

    -- 按钮：管理员模式
    local btn_admin = TextView(activity)
    btn_admin.setText("管理员模式")
    btn_admin.setTextColor(Color.parseColor(color_text_main))
    btn_admin.setTextSize(17)
    btn_admin.setTypeface(nil, Typeface.BOLD)
    btn_admin.setGravity(Gravity.CENTER)
    btn_admin.setBackgroundDrawable(roundedBg(color_card_inner, 26, color_border_soft, 1))
    local lp2 = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(54))
    lp2.setMargins(0, 0, 0, dp(14))
    page.addView(btn_admin, lp2)

    -- 按钮：下载 PL
    local btn_dl = TextView(activity)
    btn_dl.setText("下载PL")
    btn_dl.setTextColor(Color.parseColor(color_text_main))
    btn_dl.setTextSize(17)
    btn_dl.setTypeface(nil, Typeface.BOLD)
    btn_dl.setGravity(Gravity.CENTER)
    btn_dl.setBackgroundDrawable(roundedBg(color_card, 26, color_accent, 1))
    local lp3 = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(54))
    page.addView(btn_dl, lp3)

    -- 购买卡密：联系客服
    pressable(btn_buy, function()
        AlertDialog.Builder(activity)
            .setTitle("购买卡密")
            .setMessage("请联系俱乐部客服购买卡密。\n\n拿到卡密后，在「VIP 激活」里输入即可解锁。")
            .setPositiveButton("知道了", nil).show()
    end)

    -- 管理员模式：输密码进管理员面板
    pressable(btn_admin, function()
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

    -- 下载PL：打开下载页
    pressable(btn_dl, function()
        pcall(function()
            local intent = Intent(Intent.ACTION_VIEW)
            intent.setData(Uri.parse(PL_DOWNLOAD_URL))
            activity.startActivity(intent)
        end)
    end)

    setContentViewWithSnow(page)
end

function enterApp()
    playIntroMusic()
    local style = sp.getString("splash_style", "classic")
    if not isVipValid() then style = "classic" end
    playSplash(style, function()
        if current_user_name ~= "" and current_game_id ~= "" then
            loadMainUI("home")
        else
            showLoginScreen()
        end
    end)
end

-- 启动：先做服务器认证，认证通过再进入 PL卡密 入口页
local function startAfterAuth()
    local function enterLogin()
        if current_user_name ~= "" and current_game_id ~= "" then
            loadMainUI("home")
        else
            showLoginScreen()
        end
    end
    verifyServerAuth(function(ok, msg)
        if not ok then
            -- 认证失败：提示但继续（避免断网完全用不了）
            showToast(msg or "服务器认证失败")
        end
        if not sp.getBoolean("lang_chosen", false) then
            showLanguageScreen(function() enterLogin() end)
        else
            enterLogin()
        end
    end)
end
startAfterAuth()

-- 退出应用时停止下雪动画，避免后台一直跑
function onDestroy()
    pcall(function() stopSnow() end)
    pcall(function() stopIntroMusic() end)
end
