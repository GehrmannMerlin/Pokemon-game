extends RefCounted
## 玩家大厅、配招页与选择主角／设置昵称共用的「绯红纸影」主题。
## 取色自调整编队页：亮红 #D61B3C、暗红 #B7132E、暖白纸 #FCFDFA 与淡紫 #E7E7F5。
## 其他建档页面继续沿用 lobby_skin.gd 的暖灰色板。

# ── 取自调整编队页的主色 ─────────────────────────────────
const CRIMSON := Color("#D61B3C")
const CRIMSON_DARK := Color("#B7132E")
const CRIMSON_DEEP := Color("#8F0F24")
const CRIMSON_LIGHT := Color("#FF94A2")
const PAPER_LAVENDER := Color("#E7E7F5")
const PAPER_WARM := Color("#FCFDFA")
const INK_BLACK := Color("#09080D")

# ── 调整编队页精灵身后的淡紫面板与亮红实底按钮 ─────────
const LIGHT_PANEL := PAPER_LAVENDER
const LIGHT_PANEL_EDGE := Color("#C8C1DB")
const LIGHT_INK := Color("#181014")
const LIGHT_MUTED := Color("#5B4F6A")
const FLAT_BUTTON_HOVER := Color("#D92441")

# ── 玩家大厅：深酒色面板、绯红选项与主操作 ─────────────
const BG := Color("#200810")
const PANEL := Color("#2C0B16")
const PANEL_SOFT := Color("#3E1321")
const ROW := Color("#4D1828")
const ROW_HOVER := Color("#622035")
const LINE := Color("#8D3145")

const PRIMARY := Color("#D61B3C")
const PRIMARY_HOVER := Color("#D92441")
const PRIMARY_DARK := Color("#C41630")
const PRIMARY_EDGE := Color("#FFE1E5")
const PRIMARY_INK := Color("#FFF9EC")
const PRIMARY_TOP := Color("#D92441")
const PRIMARY_UPPER := Color("#D61B3C")
const PRIMARY_LOWER := Color("#C41630")
const PRIMARY_LOWER_LIGHT := Color("#D21F3E")
const PRIMARY_LIP := Color("#921026")
const PRIMARY_BRONZE := Color("#590B18")

const GOLD := Color("#FFDC62")
const GOLD_SOFT := Color("#FFE7A1")
const INK := Color("#FFF7EE")
const MUTED := Color("#ECBCC7")
const FAINT := Color("#C794A3")
const FOCUS := Color("#FFE58A")
const WHITE := Color("#FFFFFF")

const SELECTED := Color("#D61B3C")
const SELECTED_HOVER := Color("#DE2947")
const SELECTED_EDGE := Color("#FFA6B4")
const OUTFIT_SELECTED := Color("#B7132E")
const OPTION_TOP := Color("#982036")
const OPTION_BOTTOM := Color("#6B1628")
const OPTION_HOVER_TOP := Color("#B02842")
const OPTION_HOVER_BOTTOM := Color("#871C30")

const NOTICE_BG := Color("#42101D")
const AVATAR_BG := Color("#F4D8DF")
const PLACEHOLDER := Color("#CB93A1")
const SCENE_TINT := Color(0.33, 0.04, 0.10, 0.15)
const MODAL_DIM := Color(0.08, 0.02, 0.04, 0.84)
const SHADOW := Color(0.08, 0.01, 0.03, 0.40)

# ── 配招页：银白底、暖白纸面与绯红金属按钮 ───────────
const SILVER_PAGE_TOP := Color("#F4F5F8")
const SILVER_PAGE_BOTTOM := Color("#E5E1E8")
const PAPER := Color("#FBFAFD")
const PAPER_CARD := Color("#FFFFFF")
const PAPER_SOFT := Color("#F8F2F7")
const PAPER_DEEP := Color("#F2E8EF")
const PAPER_LINE := Color("#E4CBD4")
const PAPER_LINE_SOFT := Color("#EFDEE4")
const PAPER_INK := Color("#2C1922")
const PAPER_MUTED := Color("#755E69")
const PAPER_FAINT := Color("#8A707C")
const PAPER_SELECTED := Color("#FBE6EB")
const PAPER_SELECTED_EDGE := Color("#D61B3C")
const PAPER_LOCKED := Color("#F7F0F3")
const PAPER_LOCKED_INK := Color("#A08D96")

const METAL_TOP := Color("#DF3050")
const METAL_HIGH := Color("#D61B3C")
const METAL_LOW := Color("#B7132E")
const METAL_REFLECT := Color("#CC1833")
const METAL_LIP := Color("#730C1C")
const METAL_BRONZE := Color("#560A16")
const METAL_EDGE := Color("#FFD3DA")
const METAL_GLINT := Color("#FFF1F3")

# ── 选择主角／设置昵称：绯红纸影 ─────────────────────────
const ROSE_PAPER := PAPER_WARM
const ROSE_INK := Color("#181014")
const ROSE_MUTED := Color("#6B5560")
const ROSE_SIDE_INK := Color("#3A2530")
const ROSE_ACCENT := CRIMSON
const ROSE_ACCENT_HOVER := Color("#DE2947")
const ROSE_ACCENT_DARK := CRIMSON_DARK
const ROSE_ACCENT_SOFT := Color("#FCE4E9")
const ROSE_FOCUS := Color("#FFE58A")
const ROSE_CARD := PAPER_WARM
const ROSE_SIDE_FILL := Color("#FFF8F6")
const ROSE_CARD_EDGE := Color("#EFB8C3")
const ROSE_CARD_SHADOW := Color(0.24, 0.02, 0.05, 0.30)
const ROSE_SIDE_SHADOW := Color(0.24, 0.02, 0.05, 0.20)
const ROSE_PLATE_TOP := Color("#F1F0FA")
const ROSE_PLATE_BOTTOM := PAPER_LAVENDER
const ROSE_SIDE_PLATE_TOP := Color("#F6F5FC")
const ROSE_SIDE_PLATE_BOTTOM := Color("#EBEAF7")
const ROSE_PILL_SHADOW := Color(0.24, 0.02, 0.05, 0.20)
const ROSE_PRIMARY_TOP := Color("#D92441")
const ROSE_PRIMARY := Color("#D61B3C")
const ROSE_PRIMARY_LIP := Color("#B7132E")
const ROSE_PRIMARY_EDGE := Color("#590B18")
