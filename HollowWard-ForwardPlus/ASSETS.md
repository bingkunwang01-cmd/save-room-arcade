# 素材与生成记录

## 0.6 闹钟技能与水声、笑声

新增 `assets/clock_boundary.png`（边界六格拿出、蓄力、释放和收手动作）与 `assets/clock_prop.png`（闹钟飞行、弹落、静置和响铃姿态）使用内置 image_gen 生成／编辑。完整提示词、参考关系、最终文件记录见 [ASSET-PROMPTS-v0.6.json](ASSET-PROMPTS-v0.6.json)。投掷时的独立闹钟由 Godot 刚体绘制，手部图中的离手闹钟已通过生图编辑移除，避免重复显示。

`tools/make_audio_v06.py` 新增七个原创合成声音：`clock_draw.wav`、`clock_throw.wav`、`clock_impact.wav`、`clock_ring.wav`、`water_splash.wav`、`water_step.wav` 和 `clown_laugh.wav`。笑声通过声门谐波、/ha/ 共振峰、气声起音与短回声合成，不含采样的人声。小丑实际使用独立笑声轨道，具有三维定位、距离衰减和额外的近距离增益。

二层水洼为原生像素化着色器与一个 MultiMesh 绘制批次，包含不规则边缘、弱反光和波纹，不使用外部图片素材。

## 0.5 新角色、敌人与门面

以下七个最终文件使用内置 image_gen 生成或编辑并已放入项目。完整提示词、参考关系、生成文件与透明背景修正记录见 [ASSET-PROMPTS-v0.5.json](ASSET-PROMPTS-v0.5.json)。东海帝皇的服装参考来自 [Cygames 官方角色页](https://umamusume.jp/character/tokaiteio/)，游戏使用本次新生成的像素图。

| 文件 | 用途 |
|---|---|
| assets/teio.png | 东海帝皇全身选择立绘 |
| assets/hands_teio.png | 帝皇空手视角，白色右手手套与紫色左手手套 |
| assets/weapon_teio.png | 帝皇九格武器动作，由既有武器图集编辑袖口和手套 |
| assets/kick_teio.png | 帝皇三格踢腿动作，白底已用内置生图工具移除 |
| assets/monster_forms.png | 三种新浮游怪外形，每种四个观察方向／动作 |
| assets/clown.png | 小丑正面走路两帧、爬行与背面 |
| assets/entrance_doors.png | 左右配对的医院入口门面 |

0.5 新增 15 个音频由 `tools/make_audio_v05.py` 使用数值合成生成，包含三层环境底噪、局部环境循环、随机敲击与器械声、小丑声、警告配乐、警报提示和房门声，不使用录制的人声、现成歌曲或其他游戏音轨。

## 0.3 新增动作与场景

以下七张使用内置 imagegen 生成或编辑，最终提示词及参考关系完整保存在 [ASSET-PROMPTS-v0.3.json](ASSET-PROMPTS-v0.3.json)。边界持枪图以沙耶香图集为版式参考，只替换为边界的裸手和灰白袖口，保持同一把武器和动作尺寸。图集在 Godot 中按格播放，枪口火光由游戏实时特效绘制。

| 文件 | 用途 |
|---|---|
| assets/weapon_boundary.png | 边界九格持枪、后坐、上弹、收枪与取枪动作 |
| assets/weapon_sayaka.png | 沙耶香九格对应动作 |
| assets/kick_boundary.png | 边界三格踢腿动作 |
| assets/kick_sayaka.png | 沙耶香三格踢腿动作 |
| assets/textures_surgery.png | 二层白蓝手术区四格材质 |
| assets/textures_isolation.png | 三层锈黄隔离区四格材质 |
| assets/interaction_textures.png | 木板、柜门、金属通风管与弹药图案 |

新增音效为原创合成：开枪、空膛、上弹、拾取弹药、踢腿、木板破裂、柜门和爬行，生成脚本见 tools/make_audio_v03.py。

## 0.2 新增界面素材

以下三张均使用内置 imagegen 生成，保存到项目 assets/，通过 Godot 图集区域显示。PNG 原图保留；血条填充、按钮文字、生命数字和按钮交互由程序实时绘制，以支持中英文和生命变化。

### assets/ui_health_frame.png

Use case: stylized-concept. Asset type: ONE usable pixel-art health bar FRAME for a retro first-person horror mobile game, no words. Very wide horizontal composition about 4:1. A distressed dark oxidized metal rectangular frame, scratched ivory edge, small dark crimson blood smears and two short drips on the outer rim. The entire rectangular central slot is genuinely transparent and empty so game code can put a changing red health fill beneath it. All outside area is actually transparent as well. Frame occupies nearly the full image width with only a small safety margin, horizontal thickness modest. Crisp carefully clustered Doom-era pixels, readable on a phone, muted charcoal/ivory/crimson palette, no glow, no symbols, no numerals, no background, no checkerboard.

### assets/ui_button.png

Use case: stylized-concept. Asset type: ONE wide horizontal empty menu button background for a polished pixel-art horror game, about 4:1 aspect. Weathered gray-green hospital metal nameplate with a thin chipped ivory border and dark nearly-black center, dark crimson blood splatters concentrated on the left rim and upper-right corner, two short blood drips below. Center must be clean and empty for English or Chinese labels rendered later by the game. Entire plate fully inside image, minimal transparent padding outside, genuinely transparent background. Crisp detailed Doom-era pixel clusters, legible silhouette at mobile sizes, no text, no letters, no logos, no extra buttons.

### assets/ui_icons.png

Use case: stylized-concept. Asset type: ONE square 2 by 2 evenly spaced UI icon atlas on actual transparency, four isolated icons in equal quadrants. Top-left: ivory pause symbol, two thick vertical chipped metal bars. Top-right: ivory gear settings icon with hollow center and 8 simple teeth. Bottom-left: small closed brown-gold hardcover book with ivory page edges. Bottom-right: left-pointing return arrow in chipped ivory metal. Same visual size and centered within each quadrant, generous transparent gutters, all icons completely inside their cells. Small crimson dried blood smears on each icon. Detailed crisp retro pixel-art for horror hospital mobile UI, bold simple readable silhouettes, muted ivory/gray/crimson palette, no background, no checkerboard, no words, no labels, no frames.

## 0.1 原有素材

图像使用本次会话的内置 **imagegen** 工具生成，未使用 API/CLI 回退。所有游戏引用的图像均已复制到项目 `assets/`。下列为最终使用的提示词；边界立绘与手部使用用户提供的自设图作参考。

| 文件 | 用途 |
|---|---|
| assets/hospital.png | 医院入口主菜单背景 |
| assets/monster.png | 四格像素怪物动画/朝向图集 |
| assets/textures.png | 墙壁、地面、天花板、门四格纹理图集 |
| assets/boundary.png | 边界角色选择立绘 |
| assets/sayaka.png | 美树沙耶香角色选择立绘 |
| assets/hands_boundary.png | 边界第一人称手部 |
| assets/hands_sayaka.png | 美树沙耶香第一人称手部 |

## hospital.png

Use case: stylized-concept. Asset type: finished 16:9 game main menu background, no UI or text. Create richly detailed late-1990s Doom-like pixel art of an abandoned three-story hospital entrance at night, seen from outside at eye level. Hospital double doors centered slightly right, one dim flickering green lamp above, broken concrete steps, rusty wheelchair beside the entrance, dark windows, a little dark crimson blood smeared near the threshold. Cold desaturated green-gray and dirty ivory palette, warm rust and dark blood accents. Ominous fog and oppressive darkness, but readable architecture. Crisp deliberate pixel clusters and textured shading, polished retro horror game art, not minimal, not photorealistic. Keep left third darker and relatively uncluttered for menu typography that will be added in code. No humans, no faces, no words, no logo, no watermark. Landscape wide composition.

## monster.png

Use case: stylized-concept. Asset type: one square transparent game sprite sheet, 2 columns by 2 rows equal quadrants, four isolated views of the SAME original horror monster, no labels. A sinister dirty yellow spherical creature with a huge open wedge mouth occupying half its body, uneven sharp ivory teeth, black gums, smeared dark crimson blood around its mouth, small sinister dark eyes. No arms or legs. It floats slightly off the ground. Not a recognizable branded character. Four equally sized full-body poses centered in each quadrant with generous transparent gutters: top-left front mouth gaping, top-right front mouth half closed, bottom-left left three-quarter gaping, bottom-right back view showing grimy yellow rounded shell and blood cracks. Consistent scale and design. Richly detailed Doom-era pixel sprite art with hand-placed crisp pixel clusters, limited palette, dramatic dark shading, highly readable silhouette, NOT smooth 3D render, no gradients. Dark frightening horror design, no dismemberment or bodies. Actual transparent background, no checkerboard, no text, no shadow outside sprites.

## textures.png

Use case: stylized-concept. Asset type: perfectly aligned square 2 by 2 game texture atlas, four square tiles, no gutters, no text. Richly detailed Doom-style pixel art abandoned hospital materials. Top-left quadrant: flat front-on dirty ivory plaster wall, lower half dull institutional green ceramic tiles with thin dark grout, peeling paint and damp cracks. Top-right quadrant: flat top-down gray-green square hospital floor tiles with subtle grime and a few small dark crimson dried blood stains, seamless edges. Bottom-left quadrant: flat hospital acoustic ceiling tiles and subtle water stains, no light fixtures. Bottom-right quadrant: rusty green painted metal door material. Every quadrant exactly fills its square, flat texture sample only, no perspective, no objects, no lighting cast shadows, no letters, no borders or labels. Crisp deliberate pixel texture with coherent muted gray-green palette and fine readable detail. All four materials should tile.

## boundary.png

Use case: stylized-concept. Asset type: ONE polished pixel-art full-body character selection sprite on a transparent background. The attached image is the character identity and clothing reference: preserve very long messy black hair, long fringe covering both eyes, black choker, oversized light gray-white button-up shirt with loose cuffs, black shorts, black thigh-high stockings with straps, chunky black lace-up boots. Character name Boundary. Neutral standing pose facing front, arms relaxed, understated eerie mood, natural adult proportions, no chibi exaggeration. High detail retro horror game pixel art, crisp deliberate pixel clusters, subtle cool gray and black shading, readable silhouette. Full head and both boots within frame, generous transparent padding. No props, no lettering, no watermark, no background, no extra figures.

## sayaka.png

Use case: stylized-concept. Asset type: ONE full-body pixel-art character selection sprite on an actually transparent background. Miki Sayaka from Puella Magi Madoka Magica in her canonical blue-white magical girl outfit: short asymmetrical blue bob hair with small hair ornament, blue eyes, white cape with high collar, fitted white-and-blue bodice with gold accents, blue skirt, blue-and-white boots and gloves. Faithful recognizable outfit, neutral standing pose facing front, arms relaxed, empty hands, no sword. Polished detailed retro game pixel sprite, crisp deliberate pixel clusters, consistent muted lighting to fit a spooky hospital game, natural proportions, fully clothed, nonsexual presentation. Full head and boots in frame with transparent padding, no background, no words, no watermark.

## hands_boundary.png

Use case: stylized-concept. Asset type: transparent first-person hands overlay for a Doom-style horror game, landscape 16:9. The attached image is a clothing and character reference only. Create ONLY two slender pale hands and forearms wearing the same oversized gray-white button-up shirt, with loose wrinkled cuffs and matching fabric. First-person view looking forward, empty hands slightly raised nervously, hands entering from the lower left and lower right edges, fingers naturally partly curled. Both hands are fully visible within the bottom third, central and upper two-thirds fully transparent so the game world can be seen. No head, no torso, no legs, no weapon, no objects, no accessories added. Detailed polished retro pixel art, crisp pixel clusters and limited cool gray palette, modest shadowing, proportions consistent with the reference. Actual transparent background, no checkerboard, no text, no watermark.

## hands_sayaka.png

Use case: stylized-concept. Asset type: transparent 16:9 first-person hands overlay for Miki Sayaka from Puella Magi Madoka Magica, wearing her recognizable blue-white magical girl outfit. ONLY the two empty gloved hands and forearms entering from bottom left and bottom right, wearing her white gloves and blue-white wrist cuffs with subtle gold trim. Hands relaxed partly curled in a cautious walking pose, both occupy the bottom third of the image. Central and upper two-thirds fully transparent. No weapon, no sword, no head, no body, no legs, no text. Detailed crisp Doom-era pixel art, cool muted palette, consistent scale and natural anatomy, actual transparent background.

## 其他素材

0.4 新增 `assets/interiors_atlas.png`：内置 image_gen 生成的 4×4 医院内饰纹理图集，最终文件已复制到项目中。原生成文件 `exec-b92d4961-03c5-46ae-bc7c-cd4d2a6b7150.png`。完整提示词及生成模式见 `ASSET-PROMPTS-v0.4.json`。依次包含告示板、X 光片、旧窗户、观察窗门、药品柜、钢材、隔离帘、旧油漆、钟表、洗手海报、隔离标志、物资箱、电脑屏幕、座椅布料、器械盘与氧气瓶标记。没有对生成图进行后期图像编辑，通过引擎 UV 使用图集。

0.4 新增家具、扶手、门框、灯具等为 `scripts/ward_interiors.gd` 生成的原创低面数网格，静态表面按材质合并；动态心电屏使用原生着色器。

音效为本次原创合成：环境低鸣、心跳、脚步、翻书、门、怪物、突脸、冻结与侦测。生成脚本 `tools/make_audio.py` 随源码提供。怪物声音由单声道三维音源按距离衰减并左右定位。

书本、病床、灯管、门和医院结构使用 Godot 程序化网格。图标为项目 SVG。Noto Sans SC 字体来自 Google Fonts，采用随附 SIL Open Font License。游戏角色选择中的美树沙耶香来自用户指定的《魔法少女小圆》角色设定。


## 0.7 新素材

使用已读取的 imagegen 技能及内置 image_gen.imagegen，透明背景，未经 Python 或其他工具做后期图像编辑。最终 PNG 均已复制至项目 `assets/`，不会依赖本机生成目录。完整提示词、参考图和原生成文件名见 `ASSET-PROMPTS-v0.7.json`。

| 文件 | 用途 | 布局 |
|---|---|---|
| kick_teio_v07.png | 修正帝皇朝前踢腿的脚背视角 | 3×1 |
| vault_boundary.png | 边界裸手与灰白宽袖的翻越动画 | 3×2 |
| vault_sayaka.png | 沙耶香白手套、蓝白金色袖口翻越 | 3×2 |
| vault_teio.png | 帝皇左紫右白手套、金色菱纹袖口翻越 | 3×2 |
| shadows.png | 长臂、兜帽、扭曲三种原创影子 | 3×1 |

`red_charge.wav`、`shadow_awaken.wav`、`shadow_breath.wav`、`vault_rustle.wav`、`vault_land.wav` 为原创程序合成音效，脚本为 `tools/make_audio_v07.py`，未采样真人声音。三楼可翻越的箱子与路障使用原创原生网格和既有木纹材质。


## 0.8 新素材

本版使用 imagegen 技能与内置 image_gen.imagegen：`assets/hound.png` 为 2×2 四格原创灰色猎犬图集；`assets/push_boundary.png`、`assets/push_sayaka.png`、`assets/push_teio.png` 为 3×2 六格推开动作。边界为灰白衬衫裸手；沙耶香为白手套、蓝白椭圆金饰袖口；帝皇为左紫右白手套及蓝金菱纹袖口。最终文件均复制进项目，保留生成的真实 alpha；没有通过 Python 或其他程序编辑图像。PNG 检查只读取像素与 alpha。

完整最终提示词、参考关系和生成文件名见 `ASSET-PROMPTS-v0.8.json`，亦保留未选用的初稿和编辑尝试记录。初稿不参与游戏资源加载。

`gas_leak.wav`、`gas_cough.wav`、`earthquake.wav`、`hound_breath.wav`、`hound_grab.wav`、`hound_release.wav` 为 `tools/make_audio_v08.py` 原创合成声音，无采样语音。绿色雾气采用三个 MultiMesh 绘制批次和原生像素化着色器；地震裂缝、木箱塌落物使用原创原生网格与已有材质。


## 0.9 角色、动作、配乐与脚步

九张新增透明 PNG 均通过 imagegen 技能和内置 image_gen.imagegen 生成／编辑，最终文件已复制至项目，不依赖生成缓存路径。完整提示词、参考图关系和生成文件名见 `ASSET-PROMPTS-v0.9.json`。没有使用 Python 或其他图像编辑工具修改图像；Godot 在运行时读取图集格点、组合角色动作和绘制透视标记。

| 文件 | 用途与布局 |
|---|---|
| assets/hai.png | 骇的黑斗篷、黑色鸟嘴面具立绘 |
| assets/hai_actions.png | 骇九格待机、回溯、格挡、击掌、倒地与起身手部，3×3 |
| assets/run_teio.png | 帝皇交替摆臂奔跑，2×2 |
| assets/hound_grip_boundary.png | 边界与猎犬真实接触的咬袖、拉扯、推离动作，3×2 |
| assets/hound_grip_sayaka.png | 沙耶香服装版本，3×2 |
| assets/hound_grip_teio.png | 帝皇服装版本，3×2 |
| assets/hound_grip_hai.png | 骇黑手套／黑袖版本，3×2 |
| assets/vault_hai.png | 骇翻越手部，3×2 |
| assets/kick_hai.png | 骇朝前踢出的黑靴，3×1 |

三首音乐 `bgm_admissions.ogg`、`bgm_surgery.ogg`、`bgm_warehouse.ogg` 为本项目原创本地合成曲，具有不同节拍、和声、旋律、音色和立体声回声。技能音效 `hai_clap.wav`、`hai_rewind.wav`、`hai_guard.wav`、`hai_fall.wav`、`run_whoosh.wav` 同为原创合成。随附 `tools/make_audio_v09.py` 保存完整谱面与生成过程，无外部录音采样或服务依赖。

脚步素材来自 [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds)，作者 Kenney (www.kenney.nl)，CC0；官网下载包内 `License.txt` 已保留为 `assets/foley/KENNEY-LICENSE.txt`。使用 `footstep_concrete_000..004.ogg`、`footstep_carpet_000..004.ogg`、`footstep_wood_000..004.ogg` 共 15 个原始音频。许可允许随游戏和源码分发。未使用在线音乐生成服务的输出。

## 0.10 格挡图集与动作调整

`assets/guard_hai_v010.png` 为内置 image_gen.imagegen 生成的 2×2 透明图集，以 `hai_actions.png` 为服装参考，分别表现握拳抬手、稳定拳击护头、轻微重心变化、放下双手；使用贴身黑手套及斗篷袖口，不含面部或身体。原生成文件为 `exec-2f71f59b-46e4-418e-b8f0-57d702d1766d.png`，已复制进项目，无外部缓存依赖。完整提示词及参考关系见 `ASSET-PROMPTS-v0.10.json`。未做后期图像编辑。

帝皇奔跑使用已有 `run_teio.png`，通过两个独立 Godot AtlasTexture 区域分别绘制左右手，以连续小幅反向平移替代快速换帧，没有改动原 PNG。透视使用怪物原图集低透明度绘制。一楼原配乐文件保留于源码以记录创作素材，运行时不会播放；二、三楼配乐与所有环境音效沿用原素材。

## 0.11 术师与蠕虫

四张新增图片均由内置 image_gen.imagegen 生成，保留透明 alpha，已复制进项目 `assets/`；没有后期图像编辑。完整提示词和生成文件名见 `ASSET-PROMPTS-v0.11.json`。

| 文件 | 用途 |
|---|---|
| assets/sorcerer.png | 19 岁成年术师立绘：灰白法袍、遮脸面具、琥珀色眼睛、绑腿与黑靴 |
| assets/weapon_sorcerer.png | 灰白法袍袖口的九格单发枪动作，3×3 |
| assets/blink_sorcerer.png | 术师空手、抬手施法、瞬移、收手，2×2 |
| assets/worm_atlas.png | 蠕虫正面头、侧面头、单节身体、尾部，2×2；运行时装配九节并跟随路径 |

术师的踢板、翻越和猎犬互动沿用边界的灰白袖口裸手／黑靴图集。新铁架、金属档案门、数字面板、金色生命书及吊灯均为原创 Godot 原生网格，使用项目既有纹理及材质；没有生成或下载额外图片。蠕虫近距离低鸣沿用原创 `monster.wav` 并降低音高，跨墙声与瞬移音效沿用已有原创素材。

## 0.12 术师专属动作

本版替换上方 0.11 沿用边界互动素材的做法。四张新图集通过 imagegen 技能及内置 image_gen.imagegen 生成，以术师立绘、法袍手部为服装参考，猎犬动作另以旧猎犬图集为犬种与接触姿态参考。最终 PNG 已复制进项目，保留生成的透明度，没有使用其他程序做后期图像编辑。

| 文件 | 布局与用途 |
|---|---|
| assets/kick_sorcerer.png | 3×1：黑靴、灰色绑腿及法袍下摆，准备／踢出／收脚 |
| assets/vault_sorcerer.png | 3×2：灰白法袍裸手的完整六格翻越 |
| assets/hound_grip_sorcerer.png | 3×2：猎犬扑近、咬住法袍、拉扯、松口和退开，手与犬实际接触 |
| assets/push_sorcerer.png | 3×2：按住推开时，从抓颈圈到撑开手臂、推离的专用接触动作 |

完整提示词、各图的参考文件和原始生成文件名见 `ASSET-PROMPTS-v0.12.json`。运行时直接按图集读取；不再把术师动作材质指向边界。已有四名角色的素材仍保留，用于各自的动作。

## 0.13 游戏机、美化与图标

以下六张 PNG 使用 imagegen 技能及内置 image_gen.imagegen 生成，最终文件直接复制进项目；边框和图集保留生成的透明 alpha，没有使用其他程序做后期图像编辑。完整原始提示词、原生成文件名及最终路径见 `ASSET-PROMPTS-v0.13.json`。

| 文件 | 用途 |
|---|---|
| assets/ui_minimap_frame.png | 带轻微血迹、锈蚀与暗金边的小地图矩形边框，透明中心 |
| assets/ui_joystick_ring.png | 同风格圆形触控摇杆装饰环，透明中心 |
| assets/ui_character_frame.png | 同风格纵向角色选择卡边框，透明中心 |
| assets/icon_maze_ps2.png | 复古 PS2 气氛的俯视医院迷宫图标，红色出口；Godot 按安卓图标资源尺寸原生导出 |
| assets/arcade_symbols.png | 5×4 等格抽奖符号图集；取消西瓜，19 个结果与一个装饰硬币 |
| assets/arcade_creatures.png | 3×2：黑色红眼追逐者、刀子熊、炸弹巨怪、恶魔、飞蛾群、触手 |

入口机器、拉杆、投币口、火球和炸弹、绿黄红爆炸圈为 Godot 原生网格；没有下载外部图片。三轮显示与界面按图集区域读取图片。

九种新增原创音频由 `tools/make_audio_v013.py` 合成：`bear_musicbox.wav`、`slot_spin.wav`、`slot_win.wav`、`slot_empty.wav`、`slot_curse.wav`、`arcade_explosion.wav`、`fire_launch.wav`、`bomb_throw.wav`、`moth_swarm.wav`。没有引用现成歌曲；音乐盒循环为本项目原创音符与音色。

## 0.14 书本、楼梯、沙耶香与游乐场

以下八张 PNG 均由内置 image_gen.imagegen 生成或编辑，最终文件复制进项目；透明图保留生成的 alpha，没有使用 Python 或其他程序编辑图像像素。完整提示词、参考文件和生成文件名保存于 `ASSET-PROMPTS-v0.14.json`。

| 文件 | 布局与用途 |
|---|---|
| assets/book_materials_v014.png | 4×4：普通／蓝／红／金四行，每行依次为封面、封底、书脊和纸页；贴到真正三维书本上 |
| assets/stair_materials_v014.png | 2×2：防滑踏面、竖直阶面、旧金属和瓷砖；八级台阶与扶手使用生成材质 |
| assets/sword_guard_sayaka_v014.png | 3×2：拔剑、架剑、稳定格挡、撞击火花、松势、放下 |
| assets/sword_throw_sayaka_forward_v014.png | 最终采用的 3×2 投剑动作；从拔出转为朝前缩短透视，再松手和空手收回 |
| assets/sword_throw_sayaka_v014.png | 初次生成的投掷参考；后半段方向已经由上方 forward 版替换，不用于实际动作 |
| assets/arcade_prize_frames_v014.png | 2×1：绿色黄铜正面奖品边框、暗红骷髅负面边框，中心透明 |
| assets/arcade_ornaments_v014.png | 2×2：闭合小丑盒、弹出小丑盒、小丑冠饰、南瓜组合 |
| assets/arcade_cabinet_materials_v014.png | 2×2：深紫机壳、黄铜、菱格星纹和铁质扬声器面板 |

书本、台阶、扶手、三维剑、改良机壳、拉杆、滚筒和悬挂彩灯均为 Godot 原生网格；图集在运行时按 UV 或区域读取。没有用平面图片代替可通行的楼梯碰撞或飞行中的剑。

本版在线音源为 Machine 的 `Dark Carnival (extended)`（CC BY 3.0）、Slap Alert 的 `Double ping`（CC0）、jack126guy 的老虎机出币录音经 Slap Alert 提供的下载版（CC0）。具体链接、作者、许可和转换说明见 `assets/AUDIO-CREDITS-v0.14.txt`，并列在游戏设置页。原始声音分别转换为 `bgm_arcade_carnival.ogg`、`slot_spin_v014.wav`、`slot_payout_v014.wav`。四种 `sword_*.wav` 由 `tools/make_audio_v014.py` 原创合成。

## 0.15 对齐格挡、炸弹人和派对

五张新增 PNG 使用 imagegen 技能及内置 image_gen.imagegen 生成或编辑，均直接复制入源码。透明动作图保留生成的真实 alpha，原图未经 Python 或其他程序修改像素。完整提示词、参考关系及生成文件名见 `ASSET-PROMPTS-v0.15.json`。

| 文件 | 布局与用途 |
|---|---|
| assets/guard_sayaka_aligned_v015.png | 3×2，重画沙耶香拔剑、抬剑、架剑、格挡火花、松势、放下；两侧袖子统一延伸至单格底边 |
| assets/bomber_walk_v015.png | 2×2，炸弹人四步沉重行走循环 |
| assets/bomber_charge_v015.png | 3×2，三格蓄力、两格直线冲刺和一格受阻收势 |
| assets/revel_clown_v015.png | 3×2，狂欢小丑两格行走、举盒、抛盒、爬行和背面 |
| assets/party_decor_atlas_v015.png | 2×3，前五格为不同派对／邪恶小丑画，第六格为紫色派对地毯 |

小丑盒子沿用已生成的 `arcade_ornaments_v014.png`，在 Godot 中制作抛出弧线和实体随机游走；不增加音频体积。装饰画采用原生三维框体及实际墙面位置，地毯合并为单网格。

本版仅调整 Godot `.import` 设置，由引擎将原始 PNG 生成有损压缩运行资源（质量 0.72，普通贴图上限 1024，手部动作上限 1536），保留透明度和最近邻采样；源码保留全部原图。`assets/font_ui_subset_v015.ttf` 从原 Source Han Sans SC 字体按界面所需字符取子集，固定中等字重，改名 `Hollow Ward UI`，保留版权和 SIL OFL 授权；原完整字体仍附源码，APK 仅携带子集。再生成步骤在 `tools/prepare_mobile_v015.py`，构建报告在 `tools/mobile-assets-v015.json`。

## 0.16 恢复原尺寸与派对内饰

0.15 的压缩说明仅为历史记录。本版 74 张 PNG 全部恢复原尺寸、无损导入，运行时保持完整原图尺寸；完整 Source Han Sans SC `font.ttf` 重新用于中英文界面，旧子集不再加载，也不打入 APK。完整字体的版权和 SIL OFL 许可证继续随游戏及源码提供。`tools/asset-restore-v016.json` 保存恢复报告。

`assets/party_props_materials_v016.png` 由 imagegen 技能及内置 image_gen.imagegen 新生成。2×2 四格依次为酒红／紫色弄臣纹桌布、香草奶油与樱桃果酱蛋糕、雕花胡桃木、旧黄铜机械纹。原始 PNG 直接复制进项目，未使用 Python 或其他程序编辑图像像素。完整提示词和生成文件名在 `ASSET-PROMPTS-v0.16.json`。

派对桌、悬垂桌布、双层蛋糕、奶油、蜡烛、杯盘、八音盒木壳／铰链／滚筒／梳齿／转动人偶，以及气球和细绳均为 Godot 原生三维网格。桌腿、奶油装饰、蜡烛和机械梳齿采用 MultiMesh 合并相同几何体。气球为低多边形立体形状，无需新增平面贴图。派对地毯和五幅画继续使用已生成的 `party_decor_atlas_v015.png`。

`assets/party_musicbox_v016.wav` 为原创 24 秒机械八音盒循环，包含自写小调旋律、金属泛音、微弱机械轻响和回声，没有外部采样、现成歌曲或在线音源。完整音符、合成过程和生成脚本附源码 `tools/make_audio_v016.py`，需要 Python NumPy。运行时使用实体旁的空间声源，保留既有背景音乐的来源与许可。`MusicBox-Preview.ogg` 为同一音源的试听转码。
v0.19 Foley uses Kenney's CC0 RPG Audio (bookFlip2 via receptron/jinglescript) and Impact Sounds (edited metallic, wooden and shoe impacts). The firearm report is an original layered noise transient and low-frequency tail.
