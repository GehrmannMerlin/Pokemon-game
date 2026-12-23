extends RefCounted
## Source-backed weight and evolution facts for selectable playtest species.
## Weight is stored in 0.1 kg integer units. Revision and field mapping are
## documented in docs/自由对战携带物二期验收/资料核对.md.

const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")

const HEAVY_METAL_ABILITY_ID := 134
const LIGHT_METAL_ABILITY_ID := 135
const MIN_WEIGHT_UNITS := 1

const SPECIES_DATA_BY_FORM := {
	"1:0": {"name":"妙蛙种子","weight_units":69,"evolution_targets":["Ivysaur"]},
	"2:0": {"name":"妙蛙草","weight_units":130,"evolution_targets":["Venusaur"]},
	"3:0": {"name":"妙蛙花","weight_units":1000,"evolution_targets":[]},
	"4:0": {"name":"小火龙","weight_units":85,"evolution_targets":["Charmeleon"]},
	"5:0": {"name":"火恐龙","weight_units":190,"evolution_targets":["Charizard"]},
	"6:0": {"name":"喷火龙","weight_units":905,"evolution_targets":[]},
	"7:0": {"name":"杰尼龟","weight_units":90,"evolution_targets":["Wartortle"]},
	"8:0": {"name":"卡咪龟","weight_units":225,"evolution_targets":["Blastoise"]},
	"9:0": {"name":"水箭龟","weight_units":855,"evolution_targets":[]},
	"10:0": {"name":"绿毛虫","weight_units":29,"evolution_targets":["Metapod"]},
	"11:0": {"name":"铁甲蛹","weight_units":99,"evolution_targets":["Butterfree"]},
	"12:0": {"name":"巴大蝶","weight_units":320,"evolution_targets":[]},
	"13:0": {"name":"独角虫","weight_units":32,"evolution_targets":["Kakuna"]},
	"14:0": {"name":"铁壳蛹","weight_units":100,"evolution_targets":["Beedrill"]},
	"15:0": {"name":"大针蜂","weight_units":295,"evolution_targets":[]},
	"16:0": {"name":"波波","weight_units":18,"evolution_targets":["Pidgeotto"]},
	"17:0": {"name":"比比鸟","weight_units":300,"evolution_targets":["Pidgeot"]},
	"18:0": {"name":"大比鸟","weight_units":395,"evolution_targets":[]},
	"19:0": {"name":"小拉达","weight_units":35,"evolution_targets":["Raticate"]},
	"20:0": {"name":"拉达","weight_units":185,"evolution_targets":[]},
	"21:0": {"name":"烈雀","weight_units":20,"evolution_targets":["Fearow"]},
	"22:0": {"name":"大嘴雀","weight_units":380,"evolution_targets":[]},
	"23:0": {"name":"阿柏蛇","weight_units":69,"evolution_targets":["Arbok"]},
	"24:0": {"name":"阿柏怪","weight_units":650,"evolution_targets":[]},
	"25:0": {"name":"皮卡丘","weight_units":60,"evolution_targets":["Raichu","Raichu-Alola"]},
	"26:0": {"name":"雷丘","weight_units":300,"evolution_targets":[]},
	"27:0": {"name":"穿山鼠","weight_units":120,"evolution_targets":["Sandslash"]},
	"28:0": {"name":"穿山王","weight_units":295,"evolution_targets":[]},
	"29:0": {"name":"尼多兰","weight_units":70,"evolution_targets":["Nidorina"]},
	"30:0": {"name":"尼多娜","weight_units":200,"evolution_targets":["Nidoqueen"]},
	"31:0": {"name":"尼多后","weight_units":600,"evolution_targets":[]},
	"32:0": {"name":"尼多朗","weight_units":90,"evolution_targets":["Nidorino"]},
	"33:0": {"name":"尼多力诺","weight_units":195,"evolution_targets":["Nidoking"]},
	"34:0": {"name":"尼多王","weight_units":620,"evolution_targets":[]},
	"35:0": {"name":"皮皮","weight_units":75,"evolution_targets":["Clefable"]},
	"36:0": {"name":"皮可西","weight_units":400,"evolution_targets":[]},
	"37:0": {"name":"六尾","weight_units":99,"evolution_targets":["Ninetales"]},
	"38:0": {"name":"九尾","weight_units":199,"evolution_targets":[]},
	"39:0": {"name":"胖丁","weight_units":55,"evolution_targets":["Wigglytuff"]},
	"40:0": {"name":"胖可丁","weight_units":120,"evolution_targets":[]},
	"41:0": {"name":"超音蝠","weight_units":75,"evolution_targets":["Golbat"]},
	"42:0": {"name":"大嘴蝠","weight_units":550,"evolution_targets":["Crobat"]},
	"43:0": {"name":"走路草","weight_units":54,"evolution_targets":["Gloom"]},
	"44:0": {"name":"臭臭花","weight_units":86,"evolution_targets":["Vileplume","Bellossom"]},
	"45:0": {"name":"霸王花","weight_units":186,"evolution_targets":[]},
	"46:0": {"name":"派拉斯","weight_units":54,"evolution_targets":["Parasect"]},
	"47:0": {"name":"派拉斯特","weight_units":295,"evolution_targets":[]},
	"48:0": {"name":"毛球","weight_units":300,"evolution_targets":["Venomoth"]},
	"49:0": {"name":"摩鲁蛾","weight_units":125,"evolution_targets":[]},
	"50:0": {"name":"地鼠","weight_units":8,"evolution_targets":["Dugtrio"]},
	"51:0": {"name":"三地鼠","weight_units":333,"evolution_targets":[]},
	"52:0": {"name":"喵喵","weight_units":42,"evolution_targets":["Persian"]},
	"53:0": {"name":"猫老大","weight_units":320,"evolution_targets":[]},
	"54:0": {"name":"可达鸭","weight_units":196,"evolution_targets":["Golduck"]},
	"55:0": {"name":"哥达鸭","weight_units":766,"evolution_targets":[]},
	"56:0": {"name":"猴怪","weight_units":280,"evolution_targets":["Primeape"]},
	"57:0": {"name":"火暴猴","weight_units":320,"evolution_targets":["Annihilape"]},
	"58:0": {"name":"卡蒂狗","weight_units":190,"evolution_targets":["Arcanine"]},
	"59:0": {"name":"风速狗","weight_units":1550,"evolution_targets":[]},
	"60:0": {"name":"蚊香蝌蚪","weight_units":124,"evolution_targets":["Poliwhirl"]},
	"61:0": {"name":"蚊香君","weight_units":200,"evolution_targets":["Poliwrath","Politoed"]},
	"62:0": {"name":"蚊香泳士","weight_units":540,"evolution_targets":[]},
	"63:0": {"name":"凯西","weight_units":195,"evolution_targets":["Kadabra"]},
	"64:0": {"name":"勇基拉","weight_units":565,"evolution_targets":["Alakazam"]},
	"65:0": {"name":"胡地","weight_units":480,"evolution_targets":[]},
	"66:0": {"name":"腕力","weight_units":195,"evolution_targets":["Machoke"]},
	"67:0": {"name":"豪力","weight_units":705,"evolution_targets":["Machamp"]},
	"68:0": {"name":"怪力","weight_units":1300,"evolution_targets":[]},
	"69:0": {"name":"喇叭芽","weight_units":40,"evolution_targets":["Weepinbell"]},
	"70:0": {"name":"口呆花","weight_units":64,"evolution_targets":["Victreebel"]},
	"71:0": {"name":"大食花","weight_units":155,"evolution_targets":[]},
	"72:0": {"name":"玛瑙水母","weight_units":455,"evolution_targets":["Tentacruel"]},
	"73:0": {"name":"毒刺水母","weight_units":550,"evolution_targets":[]},
	"74:0": {"name":"小拳石","weight_units":200,"evolution_targets":["Graveler"]},
	"75:0": {"name":"隆隆石","weight_units":1050,"evolution_targets":["Golem"]},
	"76:0": {"name":"隆隆岩","weight_units":3000,"evolution_targets":[]},
	"77:0": {"name":"小火马","weight_units":300,"evolution_targets":["Rapidash"]},
	"78:0": {"name":"烈焰马","weight_units":950,"evolution_targets":[]},
	"79:0": {"name":"呆呆兽","weight_units":360,"evolution_targets":["Slowbro","Slowking"]},
	"80:0": {"name":"呆壳兽","weight_units":785,"evolution_targets":[]},
	"81:0": {"name":"小磁怪","weight_units":60,"evolution_targets":["Magneton"]},
	"82:0": {"name":"三合一磁怪","weight_units":600,"evolution_targets":["Magnezone"]},
	"83:0": {"name":"大葱鸭","weight_units":150,"evolution_targets":[]},
	"84:0": {"name":"嘟嘟","weight_units":392,"evolution_targets":["Dodrio"]},
	"85:0": {"name":"嘟嘟利","weight_units":852,"evolution_targets":[]},
	"86:0": {"name":"小海狮","weight_units":900,"evolution_targets":["Dewgong"]},
	"87:0": {"name":"白海狮","weight_units":1200,"evolution_targets":[]},
	"88:0": {"name":"臭泥","weight_units":300,"evolution_targets":["Muk"]},
	"89:0": {"name":"臭臭泥","weight_units":300,"evolution_targets":[]},
	"90:0": {"name":"大舌贝","weight_units":40,"evolution_targets":["Cloyster"]},
	"91:0": {"name":"刺甲贝","weight_units":1325,"evolution_targets":[]},
	"92:0": {"name":"鬼斯","weight_units":1,"evolution_targets":["Haunter"]},
	"93:0": {"name":"鬼斯通","weight_units":1,"evolution_targets":["Gengar"]},
	"94:0": {"name":"耿鬼","weight_units":405,"evolution_targets":[]},
	"95:0": {"name":"大岩蛇","weight_units":2100,"evolution_targets":["Steelix"]},
	"96:0": {"name":"催眠貘","weight_units":324,"evolution_targets":["Hypno"]},
	"97:0": {"name":"引梦貘人","weight_units":756,"evolution_targets":[]},
	"98:0": {"name":"大钳蟹","weight_units":65,"evolution_targets":["Kingler"]},
	"99:0": {"name":"巨钳蟹","weight_units":600,"evolution_targets":[]},
	"100:0": {"name":"霹雳电球","weight_units":104,"evolution_targets":["Electrode"]},
	"101:0": {"name":"顽皮雷弹","weight_units":666,"evolution_targets":[]},
	"102:0": {"name":"蛋蛋","weight_units":25,"evolution_targets":["Exeggutor","Exeggutor-Alola"]},
	"103:0": {"name":"椰蛋树","weight_units":1200,"evolution_targets":[]},
	"104:0": {"name":"卡拉卡拉","weight_units":65,"evolution_targets":["Marowak","Marowak-Alola"]},
	"105:0": {"name":"嘎啦嘎啦","weight_units":450,"evolution_targets":[]},
	"106:0": {"name":"飞腿郎","weight_units":498,"evolution_targets":[]},
	"107:0": {"name":"快拳郎","weight_units":502,"evolution_targets":[]},
	"108:0": {"name":"大舌头","weight_units":655,"evolution_targets":["Lickilicky"]},
	"109:0": {"name":"瓦斯弹","weight_units":10,"evolution_targets":["Weezing","Weezing-Galar"]},
	"110:0": {"name":"双弹瓦斯","weight_units":95,"evolution_targets":[]},
	"111:0": {"name":"独角犀牛","weight_units":1150,"evolution_targets":["Rhydon"]},
	"112:0": {"name":"钻角犀兽","weight_units":1200,"evolution_targets":["Rhyperior"]},
	"113:0": {"name":"吉利蛋","weight_units":346,"evolution_targets":["Blissey"]},
	"114:0": {"name":"蔓藤怪","weight_units":350,"evolution_targets":["Tangrowth"]},
	"115:0": {"name":"袋兽","weight_units":800,"evolution_targets":[]},
	"116:0": {"name":"墨海马","weight_units":80,"evolution_targets":["Seadra"]},
	"117:0": {"name":"海刺龙","weight_units":250,"evolution_targets":["Kingdra"]},
	"118:0": {"name":"角金鱼","weight_units":150,"evolution_targets":["Seaking"]},
	"119:0": {"name":"金鱼王","weight_units":390,"evolution_targets":[]},
	"120:0": {"name":"海星星","weight_units":345,"evolution_targets":["Starmie"]},
	"121:0": {"name":"宝石海星","weight_units":800,"evolution_targets":[]},
	"122:0": {"name":"魔墙人偶","weight_units":545,"evolution_targets":[]},
	"123:0": {"name":"飞天螳螂","weight_units":560,"evolution_targets":["Scizor","Kleavor"]},
	"124:0": {"name":"迷唇姐","weight_units":406,"evolution_targets":[]},
	"125:0": {"name":"电击兽","weight_units":300,"evolution_targets":["Electivire"]},
	"126:0": {"name":"鸭嘴火兽","weight_units":445,"evolution_targets":["Magmortar"]},
	"127:0": {"name":"凯罗斯","weight_units":550,"evolution_targets":[]},
	"128:0": {"name":"肯泰罗","weight_units":884,"evolution_targets":[]},
	"129:0": {"name":"鲤鱼王","weight_units":100,"evolution_targets":["Gyarados"]},
	"130:0": {"name":"暴鲤龙","weight_units":2350,"evolution_targets":[]},
	"131:0": {"name":"拉普拉斯","weight_units":2200,"evolution_targets":[]},
	"132:0": {"name":"百变怪","weight_units":40,"evolution_targets":[]},
	"133:0": {"name":"伊布","weight_units":65,"evolution_targets":["Vaporeon","Jolteon","Flareon","Espeon","Umbreon","Leafeon","Glaceon","Sylveon"]},
	"134:0": {"name":"水伊布","weight_units":290,"evolution_targets":[]},
	"135:0": {"name":"雷伊布","weight_units":245,"evolution_targets":[]},
	"136:0": {"name":"火伊布","weight_units":250,"evolution_targets":[]},
	"137:0": {"name":"多边兽","weight_units":365,"evolution_targets":["Porygon2"]},
	"138:0": {"name":"菊石兽","weight_units":75,"evolution_targets":["Omastar"]},
	"139:0": {"name":"多刺菊石兽","weight_units":350,"evolution_targets":[]},
	"140:0": {"name":"化石盔","weight_units":115,"evolution_targets":["Kabutops"]},
	"141:0": {"name":"镰刀盔","weight_units":405,"evolution_targets":[]},
	"142:0": {"name":"化石翼龙","weight_units":590,"evolution_targets":[]},
	"143:0": {"name":"卡比兽","weight_units":4600,"evolution_targets":[]},
	"144:0": {"name":"急冻鸟","weight_units":554,"evolution_targets":[]},
	"145:0": {"name":"闪电鸟","weight_units":526,"evolution_targets":[]},
	"146:0": {"name":"火焰鸟","weight_units":600,"evolution_targets":[]},
	"147:0": {"name":"迷你龙","weight_units":33,"evolution_targets":["Dragonair"]},
	"148:0": {"name":"哈克龙","weight_units":165,"evolution_targets":["Dragonite"]},
	"149:0": {"name":"快龙","weight_units":2100,"evolution_targets":[]},
	"150:0": {"name":"超梦","weight_units":1220,"evolution_targets":[]},
	"151:0": {"name":"梦幻","weight_units":40,"evolution_targets":[]},
	"152:0": {"name":"菊草叶","weight_units":64,"evolution_targets":["Bayleef"]},
	"153:0": {"name":"月桂叶","weight_units":158,"evolution_targets":["Meganium"]},
	"154:0": {"name":"大竺葵","weight_units":1005,"evolution_targets":[]},
	"155:0": {"name":"火球鼠","weight_units":79,"evolution_targets":["Quilava"]},
	"156:0": {"name":"火岩鼠","weight_units":190,"evolution_targets":["Typhlosion","Typhlosion-Hisui"]},
	"157:0": {"name":"火暴兽","weight_units":795,"evolution_targets":[]},
	"158:0": {"name":"小锯鳄","weight_units":95,"evolution_targets":["Croconaw"]},
	"159:0": {"name":"蓝鳄","weight_units":250,"evolution_targets":["Feraligatr"]},
	"160:0": {"name":"大力鳄","weight_units":888,"evolution_targets":[]},
	"161:0": {"name":"尾立","weight_units":60,"evolution_targets":["Furret"]},
	"162:0": {"name":"大尾立","weight_units":325,"evolution_targets":[]},
	"163:0": {"name":"咕咕","weight_units":212,"evolution_targets":["Noctowl"]},
	"164:0": {"name":"猫头夜鹰","weight_units":408,"evolution_targets":[]},
	"165:0": {"name":"芭瓢虫","weight_units":108,"evolution_targets":["Ledian"]},
	"166:0": {"name":"安瓢虫","weight_units":356,"evolution_targets":[]},
	"167:0": {"name":"圆丝蛛","weight_units":85,"evolution_targets":["Ariados"]},
	"168:0": {"name":"阿利多斯","weight_units":335,"evolution_targets":[]},
	"169:0": {"name":"叉字蝠","weight_units":750,"evolution_targets":[]},
	"170:0": {"name":"灯笼鱼","weight_units":120,"evolution_targets":["Lanturn"]},
	"171:0": {"name":"电灯怪","weight_units":225,"evolution_targets":[]},
	"172:0": {"name":"皮丘","weight_units":20,"evolution_targets":["Pikachu"]},
	"173:0": {"name":"皮宝宝","weight_units":30,"evolution_targets":["Clefairy"]},
	"174:0": {"name":"宝宝丁","weight_units":10,"evolution_targets":["Jigglypuff"]},
	"175:0": {"name":"波克比","weight_units":15,"evolution_targets":["Togetic"]},
	"176:0": {"name":"波克基古","weight_units":32,"evolution_targets":["Togekiss"]},
	"177:0": {"name":"天然雀","weight_units":20,"evolution_targets":["Xatu"]},
	"178:0": {"name":"天然鸟","weight_units":150,"evolution_targets":[]},
	"179:0": {"name":"咩利羊","weight_units":78,"evolution_targets":["Flaaffy"]},
	"180:0": {"name":"茸茸羊","weight_units":133,"evolution_targets":["Ampharos"]},
	"181:0": {"name":"电龙","weight_units":615,"evolution_targets":[]},
	"182:0": {"name":"美丽花","weight_units":58,"evolution_targets":[]},
	"183:0": {"name":"玛力露","weight_units":85,"evolution_targets":["Azumarill"]},
	"184:0": {"name":"玛力露丽","weight_units":285,"evolution_targets":[]},
	"185:0": {"name":"树才怪","weight_units":380,"evolution_targets":[]},
	"186:0": {"name":"蚊香蛙皇","weight_units":339,"evolution_targets":[]},
	"187:0": {"name":"毽子草","weight_units":5,"evolution_targets":["Skiploom"]},
	"188:0": {"name":"毽子花","weight_units":10,"evolution_targets":["Jumpluff"]},
	"189:0": {"name":"毽子棉","weight_units":30,"evolution_targets":[]},
	"190:0": {"name":"长尾怪手","weight_units":115,"evolution_targets":["Ambipom"]},
	"191:0": {"name":"向日种子","weight_units":18,"evolution_targets":["Sunflora"]},
	"192:0": {"name":"向日花怪","weight_units":85,"evolution_targets":[]},
	"193:0": {"name":"蜻蜻蜓","weight_units":380,"evolution_targets":["Yanmega"]},
	"194:0": {"name":"乌波","weight_units":85,"evolution_targets":["Quagsire"]},
	"195:0": {"name":"沼王","weight_units":750,"evolution_targets":[]},
	"196:0": {"name":"太阳伊布","weight_units":265,"evolution_targets":[]},
	"197:0": {"name":"月亮伊布","weight_units":270,"evolution_targets":[]},
	"198:0": {"name":"黑暗鸦","weight_units":21,"evolution_targets":["Honchkrow"]},
	"199:0": {"name":"呆呆王","weight_units":795,"evolution_targets":[]},
	"200:0": {"name":"梦妖","weight_units":10,"evolution_targets":["Mismagius"]},
	"201:0": {"name":"未知图腾","weight_units":50,"evolution_targets":[]},
	"202:0": {"name":"果然翁","weight_units":285,"evolution_targets":[]},
	"203:0": {"name":"麒麟奇","weight_units":415,"evolution_targets":["Farigiraf"]},
	"204:0": {"name":"榛果球","weight_units":72,"evolution_targets":["Forretress"]},
	"205:0": {"name":"佛烈托斯","weight_units":1258,"evolution_targets":[]},
	"206:0": {"name":"土龙弟弟","weight_units":140,"evolution_targets":["Dudunsparce","Dudunsparce-Three-Segment"]},
	"207:0": {"name":"天蝎","weight_units":648,"evolution_targets":["Gliscor"]},
	"208:0": {"name":"大钢蛇","weight_units":4000,"evolution_targets":[]},
	"209:0": {"name":"布鲁","weight_units":78,"evolution_targets":["Granbull"]},
	"210:0": {"name":"布鲁皇","weight_units":487,"evolution_targets":[]},
	"211:0": {"name":"千针鱼","weight_units":39,"evolution_targets":[]},
	"212:0": {"name":"巨钳螳螂","weight_units":1180,"evolution_targets":[]},
	"213:0": {"name":"壶壶","weight_units":205,"evolution_targets":[]},
	"214:0": {"name":"赫拉克罗斯","weight_units":540,"evolution_targets":[]},
	"215:0": {"name":"狃拉","weight_units":280,"evolution_targets":["Weavile"]},
	"216:0": {"name":"熊宝宝","weight_units":88,"evolution_targets":["Ursaring"]},
	"217:0": {"name":"圈圈熊","weight_units":1258,"evolution_targets":["Ursaluna"]},
	"218:0": {"name":"熔岩虫","weight_units":350,"evolution_targets":["Magcargo"]},
	"219:0": {"name":"熔岩蜗牛","weight_units":550,"evolution_targets":[]},
	"220:0": {"name":"小山猪","weight_units":65,"evolution_targets":["Piloswine"]},
	"221:0": {"name":"长毛猪","weight_units":558,"evolution_targets":["Mamoswine"]},
	"222:0": {"name":"太阳珊瑚","weight_units":50,"evolution_targets":[]},
	"223:0": {"name":"铁炮鱼","weight_units":120,"evolution_targets":["Octillery"]},
	"224:0": {"name":"章鱼桶","weight_units":285,"evolution_targets":[]},
	"225:0": {"name":"信使鸟","weight_units":160,"evolution_targets":[]},
	"226:0": {"name":"巨翅飞鱼","weight_units":2200,"evolution_targets":[]},
	"227:0": {"name":"盔甲鸟","weight_units":505,"evolution_targets":[]},
	"228:0": {"name":"戴鲁比","weight_units":108,"evolution_targets":["Houndoom"]},
	"229:0": {"name":"黑鲁加","weight_units":350,"evolution_targets":[]},
	"230:0": {"name":"刺龙王","weight_units":1520,"evolution_targets":[]},
	"231:0": {"name":"小小象","weight_units":335,"evolution_targets":["Donphan"]},
	"232:0": {"name":"顿甲","weight_units":1200,"evolution_targets":[]},
	"233:0": {"name":"多边兽Ⅱ","weight_units":325,"evolution_targets":["Porygon-Z"]},
	"234:0": {"name":"惊角鹿","weight_units":712,"evolution_targets":["Wyrdeer"]},
	"235:0": {"name":"图图犬","weight_units":580,"evolution_targets":[]},
	"236:0": {"name":"无畏小子","weight_units":210,"evolution_targets":["Hitmonlee","Hitmonchan","Hitmontop"]},
	"237:0": {"name":"战舞郎","weight_units":480,"evolution_targets":[]},
	"238:0": {"name":"迷唇娃","weight_units":60,"evolution_targets":["Jynx"]},
	"239:0": {"name":"电击怪","weight_units":235,"evolution_targets":["Electabuzz"]},
	"240:0": {"name":"鸭嘴宝宝","weight_units":214,"evolution_targets":["Magmar"]},
	"241:0": {"name":"大奶罐","weight_units":755,"evolution_targets":[]},
	"242:0": {"name":"幸福蛋","weight_units":468,"evolution_targets":[]},
	"243:0": {"name":"雷公","weight_units":1780,"evolution_targets":[]},
	"244:0": {"name":"炎帝","weight_units":1980,"evolution_targets":[]},
	"245:0": {"name":"水君","weight_units":1870,"evolution_targets":[]},
	"246:0": {"name":"幼基拉斯","weight_units":720,"evolution_targets":["Pupitar"]},
	"247:0": {"name":"沙基拉斯","weight_units":1520,"evolution_targets":["Tyranitar"]},
	"248:0": {"name":"班基拉斯","weight_units":2020,"evolution_targets":[]},
	"249:0": {"name":"洛奇亚","weight_units":2160,"evolution_targets":[]},
	"250:0": {"name":"凤王","weight_units":1990,"evolution_targets":[]},
	"251:0": {"name":"时拉比","weight_units":50,"evolution_targets":[]},
	"252:0": {"name":"木守宫","weight_units":50,"evolution_targets":["Grovyle"]},
	"253:0": {"name":"森林蜥蜴","weight_units":216,"evolution_targets":["Sceptile"]},
	"254:0": {"name":"蜥蜴王","weight_units":522,"evolution_targets":[]},
	"255:0": {"name":"火稚鸡","weight_units":25,"evolution_targets":["Combusken"]},
	"256:0": {"name":"力壮鸡","weight_units":195,"evolution_targets":["Blaziken"]},
	"257:0": {"name":"火焰鸡","weight_units":520,"evolution_targets":[]},
	"258:0": {"name":"水跃鱼","weight_units":76,"evolution_targets":["Marshtomp"]},
	"259:0": {"name":"沼跃鱼","weight_units":280,"evolution_targets":["Swampert"]},
	"260:0": {"name":"巨沼怪","weight_units":819,"evolution_targets":[]},
	"261:0": {"name":"土狼犬","weight_units":136,"evolution_targets":["Mightyena"]},
	"262:0": {"name":"大狼犬","weight_units":370,"evolution_targets":[]},
	"263:0": {"name":"蛇纹熊","weight_units":175,"evolution_targets":["Linoone"]},
	"264:0": {"name":"直冲熊","weight_units":325,"evolution_targets":[]},
	"265:0": {"name":"刺尾虫","weight_units":36,"evolution_targets":["Silcoon","Cascoon"]},
	"266:0": {"name":"甲壳茧","weight_units":100,"evolution_targets":["Beautifly"]},
	"267:0": {"name":"狩猎凤蝶","weight_units":284,"evolution_targets":[]},
	"268:0": {"name":"盾甲茧","weight_units":115,"evolution_targets":["Dustox"]},
	"269:0": {"name":"毒粉蛾","weight_units":316,"evolution_targets":[]},
	"270:0": {"name":"莲叶童子","weight_units":26,"evolution_targets":["Lombre"]},
	"271:0": {"name":"莲帽小童","weight_units":325,"evolution_targets":["Ludicolo"]},
	"272:0": {"name":"乐天河童","weight_units":550,"evolution_targets":[]},
	"273:0": {"name":"橡实果","weight_units":40,"evolution_targets":["Nuzleaf"]},
	"274:0": {"name":"长鼻叶","weight_units":280,"evolution_targets":["Shiftry"]},
	"275:0": {"name":"狡猾天狗","weight_units":596,"evolution_targets":[]},
	"276:0": {"name":"傲骨燕","weight_units":23,"evolution_targets":["Swellow"]},
	"277:0": {"name":"大王燕","weight_units":198,"evolution_targets":[]},
	"278:0": {"name":"长翅鸥","weight_units":95,"evolution_targets":["Pelipper"]},
	"279:0": {"name":"大嘴鸥","weight_units":280,"evolution_targets":[]},
	"280:0": {"name":"拉鲁拉丝","weight_units":66,"evolution_targets":["Kirlia"]},
	"281:0": {"name":"奇鲁莉安","weight_units":202,"evolution_targets":["Gardevoir","Gallade"]},
	"282:0": {"name":"沙奈朵","weight_units":484,"evolution_targets":[]},
	"283:0": {"name":"溜溜糖球","weight_units":17,"evolution_targets":["Masquerain"]},
	"284:0": {"name":"雨翅蛾","weight_units":36,"evolution_targets":[]},
	"285:0": {"name":"蘑蘑菇","weight_units":45,"evolution_targets":["Breloom"]},
	"286:0": {"name":"斗笠菇","weight_units":392,"evolution_targets":[]},
	"287:0": {"name":"懒人獭","weight_units":240,"evolution_targets":["Vigoroth"]},
	"288:0": {"name":"过动猿","weight_units":465,"evolution_targets":["Slaking"]},
	"289:0": {"name":"请假王","weight_units":1305,"evolution_targets":[]},
	"290:0": {"name":"土居忍士","weight_units":55,"evolution_targets":["Ninjask","Shedinja"]},
	"291:0": {"name":"铁面忍者","weight_units":120,"evolution_targets":[]},
	"292:0": {"name":"脱壳忍者","weight_units":12,"evolution_targets":[]},
	"293:0": {"name":"咕妞妞","weight_units":163,"evolution_targets":["Loudred"]},
	"294:0": {"name":"吼爆弹","weight_units":405,"evolution_targets":["Exploud"]},
	"295:0": {"name":"爆音怪","weight_units":840,"evolution_targets":[]},
	"296:0": {"name":"幕下力士","weight_units":864,"evolution_targets":["Hariyama"]},
	"297:0": {"name":"铁掌力士","weight_units":2538,"evolution_targets":[]},
	"298:0": {"name":"露力丽","weight_units":20,"evolution_targets":["Marill"]},
	"299:0": {"name":"朝北鼻","weight_units":970,"evolution_targets":["Probopass"]},
	"300:0": {"name":"向尾喵","weight_units":110,"evolution_targets":["Delcatty"]},
	"301:0": {"name":"优雅猫","weight_units":326,"evolution_targets":[]},
	"302:0": {"name":"勾魂眼","weight_units":110,"evolution_targets":[]},
	"303:0": {"name":"大嘴娃","weight_units":115,"evolution_targets":[]},
	"304:0": {"name":"可可多拉","weight_units":600,"evolution_targets":["Lairon"]},
	"305:0": {"name":"可多拉","weight_units":1200,"evolution_targets":["Aggron"]},
	"306:0": {"name":"波士可多拉","weight_units":3600,"evolution_targets":[]},
	"307:0": {"name":"玛沙那","weight_units":112,"evolution_targets":["Medicham"]},
	"308:0": {"name":"恰雷姆","weight_units":315,"evolution_targets":[]},
	"309:0": {"name":"落雷兽","weight_units":152,"evolution_targets":["Manectric"]},
	"310:0": {"name":"雷电兽","weight_units":402,"evolution_targets":[]},
	"311:0": {"name":"正电拍拍","weight_units":42,"evolution_targets":[]},
	"312:0": {"name":"负电拍拍","weight_units":42,"evolution_targets":[]},
	"313:0": {"name":"电萤虫","weight_units":177,"evolution_targets":[]},
	"314:0": {"name":"甜甜萤","weight_units":177,"evolution_targets":[]},
	"315:0": {"name":"毒蔷薇","weight_units":20,"evolution_targets":["Roserade"]},
	"316:0": {"name":"溶食兽","weight_units":103,"evolution_targets":["Swalot"]},
	"317:0": {"name":"吞食兽","weight_units":800,"evolution_targets":[]},
	"318:0": {"name":"利牙鱼","weight_units":208,"evolution_targets":["Sharpedo"]},
	"319:0": {"name":"巨牙鲨","weight_units":888,"evolution_targets":[]},
	"320:0": {"name":"吼吼鲸","weight_units":1300,"evolution_targets":["Wailord"]},
	"321:0": {"name":"吼鲸王","weight_units":3980,"evolution_targets":[]},
	"322:0": {"name":"呆火驼","weight_units":240,"evolution_targets":["Camerupt"]},
	"323:0": {"name":"喷火驼","weight_units":2200,"evolution_targets":[]},
	"324:0": {"name":"煤炭龟","weight_units":804,"evolution_targets":[]},
	"325:0": {"name":"跳跳猪","weight_units":306,"evolution_targets":["Grumpig"]},
	"326:0": {"name":"噗噗猪","weight_units":715,"evolution_targets":[]},
	"327:0": {"name":"晃晃斑","weight_units":50,"evolution_targets":[]},
	"328:0": {"name":"大颚蚁","weight_units":150,"evolution_targets":["Vibrava"]},
	"329:0": {"name":"超音波幼虫","weight_units":153,"evolution_targets":["Flygon"]},
	"330:0": {"name":"沙漠蜻蜓","weight_units":820,"evolution_targets":[]},
	"331:0": {"name":"刺球仙人掌","weight_units":513,"evolution_targets":["Cacturne"]},
	"332:0": {"name":"梦歌仙人掌","weight_units":774,"evolution_targets":[]},
	"333:0": {"name":"青绵鸟","weight_units":12,"evolution_targets":["Altaria"]},
	"334:0": {"name":"七夕青鸟","weight_units":206,"evolution_targets":[]},
	"335:0": {"name":"猫鼬斩","weight_units":403,"evolution_targets":[]},
	"336:0": {"name":"饭匙蛇","weight_units":525,"evolution_targets":[]},
	"337:0": {"name":"月石","weight_units":1680,"evolution_targets":[]},
	"338:0": {"name":"太阳岩","weight_units":1540,"evolution_targets":[]},
	"339:0": {"name":"泥泥鳅","weight_units":19,"evolution_targets":["Whiscash"]},
	"340:0": {"name":"鲶鱼王","weight_units":236,"evolution_targets":[]},
	"341:0": {"name":"龙虾小兵","weight_units":115,"evolution_targets":["Crawdaunt"]},
	"342:0": {"name":"铁螯龙虾","weight_units":328,"evolution_targets":[]},
	"343:0": {"name":"天秤偶","weight_units":215,"evolution_targets":["Claydol"]},
	"344:0": {"name":"念力土偶","weight_units":1080,"evolution_targets":[]},
	"345:0": {"name":"触手百合","weight_units":238,"evolution_targets":["Cradily"]},
	"346:0": {"name":"摇篮百合","weight_units":604,"evolution_targets":[]},
	"347:0": {"name":"太古羽虫","weight_units":125,"evolution_targets":["Armaldo"]},
	"348:0": {"name":"太古盔甲","weight_units":682,"evolution_targets":[]},
	"349:0": {"name":"丑丑鱼","weight_units":74,"evolution_targets":["Milotic"]},
	"350:0": {"name":"美纳斯","weight_units":1620,"evolution_targets":[]},
	"351:0": {"name":"飘浮泡泡","weight_units":8,"evolution_targets":[]},
	"352:0": {"name":"变隐龙","weight_units":220,"evolution_targets":[]},
	"353:0": {"name":"怨影娃娃","weight_units":23,"evolution_targets":["Banette"]},
	"354:0": {"name":"诅咒娃娃","weight_units":125,"evolution_targets":[]},
	"355:0": {"name":"夜巡灵","weight_units":150,"evolution_targets":["Dusclops"]},
	"356:0": {"name":"彷徨夜灵","weight_units":306,"evolution_targets":["Dusknoir"]},
	"357:0": {"name":"热带龙","weight_units":1000,"evolution_targets":[]},
	"358:0": {"name":"风铃铃","weight_units":10,"evolution_targets":[]},
	"359:0": {"name":"阿勃梭鲁","weight_units":470,"evolution_targets":[]},
	"360:0": {"name":"小果然","weight_units":140,"evolution_targets":["Wobbuffet"]},
	"361:0": {"name":"雪童子","weight_units":168,"evolution_targets":["Glalie","Froslass"]},
	"362:0": {"name":"冰鬼护","weight_units":2565,"evolution_targets":[]},
	"363:0": {"name":"海豹球","weight_units":395,"evolution_targets":["Sealeo"]},
	"364:0": {"name":"海魔狮","weight_units":876,"evolution_targets":["Walrein"]},
	"365:0": {"name":"帝牙海狮","weight_units":1506,"evolution_targets":[]},
	"366:0": {"name":"珍珠贝","weight_units":525,"evolution_targets":["Huntail","Gorebyss"]},
	"367:0": {"name":"猎斑鱼","weight_units":270,"evolution_targets":[]},
	"368:0": {"name":"樱花鱼","weight_units":226,"evolution_targets":[]},
	"369:0": {"name":"古空棘鱼","weight_units":234,"evolution_targets":[]},
	"370:0": {"name":"爱心鱼","weight_units":87,"evolution_targets":[]},
	"371:0": {"name":"宝贝龙","weight_units":421,"evolution_targets":["Shelgon"]},
	"372:0": {"name":"甲壳龙","weight_units":1105,"evolution_targets":["Salamence"]},
	"373:0": {"name":"暴飞龙","weight_units":1026,"evolution_targets":[]},
	"374:0": {"name":"铁哑铃","weight_units":952,"evolution_targets":["Metang"]},
	"375:0": {"name":"金属怪","weight_units":2025,"evolution_targets":["Metagross"]},
	"376:0": {"name":"巨金怪","weight_units":5500,"evolution_targets":[]},
	"377:0": {"name":"雷吉洛克","weight_units":2300,"evolution_targets":[]},
	"378:0": {"name":"雷吉艾斯","weight_units":1750,"evolution_targets":[]},
	"379:0": {"name":"雷吉斯奇鲁","weight_units":2050,"evolution_targets":[]},
	"380:0": {"name":"拉帝亚斯","weight_units":400,"evolution_targets":[]},
	"381:0": {"name":"拉帝欧斯","weight_units":600,"evolution_targets":[]},
	"382:0": {"name":"盖欧卡","weight_units":3520,"evolution_targets":[]},
	"383:0": {"name":"固拉多","weight_units":9500,"evolution_targets":[]},
	"384:0": {"name":"烈空坐","weight_units":2065,"evolution_targets":[]},
	"385:0": {"name":"基拉祈","weight_units":11,"evolution_targets":[]},
	"386:0": {"name":"代欧奇希斯","weight_units":608,"evolution_targets":[]},
	"387:0": {"name":"草苗龟","weight_units":102,"evolution_targets":["Grotle"]},
	"388:0": {"name":"树林龟","weight_units":970,"evolution_targets":["Torterra"]},
	"389:0": {"name":"土台龟","weight_units":3100,"evolution_targets":[]},
	"390:0": {"name":"小火焰猴","weight_units":62,"evolution_targets":["Monferno"]},
	"391:0": {"name":"猛火猴","weight_units":220,"evolution_targets":["Infernape"]},
	"392:0": {"name":"烈焰猴","weight_units":550,"evolution_targets":[]},
	"393:0": {"name":"波加曼","weight_units":52,"evolution_targets":["Prinplup"]},
	"394:0": {"name":"波皇子","weight_units":230,"evolution_targets":["Empoleon"]},
	"395:0": {"name":"帝王拿波","weight_units":845,"evolution_targets":[]},
	"396:0": {"name":"姆克儿","weight_units":20,"evolution_targets":["Staravia"]},
	"397:0": {"name":"姆克鸟","weight_units":155,"evolution_targets":["Staraptor"]},
	"398:0": {"name":"姆克鹰","weight_units":249,"evolution_targets":[]},
	"399:0": {"name":"大牙狸","weight_units":200,"evolution_targets":["Bibarel"]},
	"400:0": {"name":"大尾狸","weight_units":315,"evolution_targets":[]},
	"401:0": {"name":"圆法师","weight_units":22,"evolution_targets":["Kricketune"]},
	"402:0": {"name":"音箱蟀","weight_units":255,"evolution_targets":[]},
	"403:0": {"name":"小猫怪","weight_units":95,"evolution_targets":["Luxio"]},
	"404:0": {"name":"勒克猫","weight_units":305,"evolution_targets":["Luxray"]},
	"405:0": {"name":"伦琴猫","weight_units":420,"evolution_targets":[]},
	"406:0": {"name":"含羞苞","weight_units":12,"evolution_targets":["Roselia"]},
	"407:0": {"name":"罗丝雷朵","weight_units":145,"evolution_targets":[]},
	"408:0": {"name":"头盖龙","weight_units":315,"evolution_targets":["Rampardos"]},
	"409:0": {"name":"战槌龙","weight_units":1025,"evolution_targets":[]},
	"410:0": {"name":"盾甲龙","weight_units":570,"evolution_targets":["Bastiodon"]},
	"411:0": {"name":"护城龙","weight_units":1495,"evolution_targets":[]},
	"412:0": {"name":"结草儿","weight_units":34,"evolution_targets":["Wormadam","Wormadam-Sandy","Wormadam-Trash","Mothim"]},
	"413:0": {"name":"结草贵妇","weight_units":65,"evolution_targets":[]},
	"414:0": {"name":"绅士蛾","weight_units":233,"evolution_targets":[]},
	"415:0": {"name":"三蜜蜂","weight_units":55,"evolution_targets":["Vespiquen"]},
	"416:0": {"name":"蜂女王","weight_units":385,"evolution_targets":[]},
	"417:0": {"name":"帕奇利兹","weight_units":39,"evolution_targets":[]},
	"418:0": {"name":"泳圈鼬","weight_units":295,"evolution_targets":["Floatzel"]},
	"419:0": {"name":"浮潜鼬","weight_units":335,"evolution_targets":[]},
	"420:0": {"name":"樱花宝","weight_units":33,"evolution_targets":["Cherrim"]},
	"421:0": {"name":"樱花儿","weight_units":93,"evolution_targets":[]},
	"422:0": {"name":"无壳海兔","weight_units":63,"evolution_targets":["Gastrodon"]},
	"423:0": {"name":"海兔兽","weight_units":299,"evolution_targets":[]},
	"424:0": {"name":"双尾怪手","weight_units":203,"evolution_targets":[]},
	"425:0": {"name":"飘飘球","weight_units":12,"evolution_targets":["Drifblim"]},
	"426:0": {"name":"随风球","weight_units":150,"evolution_targets":[]},
	"427:0": {"name":"卷卷耳","weight_units":55,"evolution_targets":["Lopunny"]},
	"428:0": {"name":"长耳兔","weight_units":333,"evolution_targets":[]},
	"429:0": {"name":"梦妖魔","weight_units":44,"evolution_targets":[]},
	"430:0": {"name":"乌鸦头头","weight_units":273,"evolution_targets":[]},
	"431:0": {"name":"魅力喵","weight_units":39,"evolution_targets":["Purugly"]},
	"432:0": {"name":"东施喵","weight_units":438,"evolution_targets":[]},
	"433:0": {"name":"铃铛响","weight_units":6,"evolution_targets":["Chimecho"]},
	"434:0": {"name":"臭鼬噗","weight_units":192,"evolution_targets":["Skuntank"]},
	"435:0": {"name":"坦克臭鼬","weight_units":380,"evolution_targets":[]},
	"436:0": {"name":"铜镜怪","weight_units":605,"evolution_targets":["Bronzong"]},
	"437:0": {"name":"青铜钟","weight_units":1870,"evolution_targets":[]},
	"438:0": {"name":"盆才怪","weight_units":150,"evolution_targets":["Sudowoodo"]},
	"439:0": {"name":"魔尼尼","weight_units":130,"evolution_targets":["Mr. Mime","Mr. Mime-Galar"]},
	"440:0": {"name":"小福蛋","weight_units":244,"evolution_targets":["Chansey"]},
	"441:0": {"name":"聒噪鸟","weight_units":19,"evolution_targets":[]},
	"442:0": {"name":"花岩怪","weight_units":1080,"evolution_targets":[]},
	"443:0": {"name":"圆陆鲨","weight_units":205,"evolution_targets":["Gabite"]},
	"444:0": {"name":"尖牙陆鲨","weight_units":560,"evolution_targets":["Garchomp"]},
	"445:0": {"name":"烈咬陆鲨","weight_units":950,"evolution_targets":[]},
	"446:0": {"name":"小卡比兽","weight_units":1050,"evolution_targets":["Snorlax"]},
	"447:0": {"name":"利欧路","weight_units":202,"evolution_targets":["Lucario"]},
	"448:0": {"name":"路卡利欧","weight_units":540,"evolution_targets":[]},
	"449:0": {"name":"沙河马","weight_units":495,"evolution_targets":["Hippowdon"]},
	"450:0": {"name":"河马兽","weight_units":3000,"evolution_targets":[]},
	"451:0": {"name":"钳尾蝎","weight_units":120,"evolution_targets":["Drapion"]},
	"452:0": {"name":"龙王蝎","weight_units":615,"evolution_targets":[]},
	"453:0": {"name":"不良蛙","weight_units":230,"evolution_targets":["Toxicroak"]},
	"454:0": {"name":"毒骷蛙","weight_units":444,"evolution_targets":[]},
	"455:0": {"name":"尖牙笼","weight_units":270,"evolution_targets":[]},
	"456:0": {"name":"荧光鱼","weight_units":70,"evolution_targets":["Lumineon"]},
	"457:0": {"name":"霓虹鱼","weight_units":240,"evolution_targets":[]},
	"458:0": {"name":"小球飞鱼","weight_units":650,"evolution_targets":["Mantine"]},
	"459:0": {"name":"雪笠怪","weight_units":505,"evolution_targets":["Abomasnow"]},
	"460:0": {"name":"暴雪王","weight_units":1355,"evolution_targets":[]},
	"461:0": {"name":"玛狃拉","weight_units":340,"evolution_targets":[]},
	"462:0": {"name":"自爆磁怪","weight_units":1800,"evolution_targets":[]},
	"463:0": {"name":"大舌舔","weight_units":1400,"evolution_targets":[]},
	"464:0": {"name":"超甲狂犀","weight_units":2828,"evolution_targets":[]},
	"465:0": {"name":"巨蔓藤","weight_units":1286,"evolution_targets":[]},
	"466:0": {"name":"电击魔兽","weight_units":1386,"evolution_targets":[]},
	"467:0": {"name":"鸭嘴炎兽","weight_units":680,"evolution_targets":[]},
	"468:0": {"name":"波克基斯","weight_units":380,"evolution_targets":[]},
	"469:0": {"name":"远古巨蜓","weight_units":515,"evolution_targets":[]},
	"470:0": {"name":"叶伊布","weight_units":255,"evolution_targets":[]},
	"471:0": {"name":"冰伊布","weight_units":259,"evolution_targets":[]},
	"472:0": {"name":"天蝎王","weight_units":425,"evolution_targets":[]},
	"473:0": {"name":"象牙猪","weight_units":2910,"evolution_targets":[]},
	"474:0": {"name":"多边兽乙型","weight_units":340,"evolution_targets":[]},
	"475:0": {"name":"艾路雷朵","weight_units":520,"evolution_targets":[]},
	"476:0": {"name":"大朝北鼻","weight_units":3400,"evolution_targets":[]},
	"477:0": {"name":"黑夜魔灵","weight_units":1066,"evolution_targets":[]},
	"478:0": {"name":"雪妖女","weight_units":266,"evolution_targets":[]},
	"479:0": {"name":"洛托姆","weight_units":3,"evolution_targets":[]},
	"480:0": {"name":"由克希","weight_units":3,"evolution_targets":[]},
	"481:0": {"name":"艾姆利多","weight_units":3,"evolution_targets":[]},
	"482:0": {"name":"亚克诺姆","weight_units":3,"evolution_targets":[]},
	"483:0": {"name":"帝牙卢卡","weight_units":6830,"evolution_targets":[]},
	"484:0": {"name":"帕路奇亚","weight_units":3360,"evolution_targets":[]},
	"485:0": {"name":"席多蓝恩","weight_units":4300,"evolution_targets":[]},
	"486:0": {"name":"雷吉奇卡斯","weight_units":4200,"evolution_targets":[]},
	"487:0": {"name":"骑拉帝纳","weight_units":7500,"evolution_targets":[]},
	"488:0": {"name":"克雷色利亚","weight_units":856,"evolution_targets":[]},
	"489:0": {"name":"霏欧纳","weight_units":31,"evolution_targets":[]},
	"490:0": {"name":"玛纳霏","weight_units":14,"evolution_targets":[]},
	"491:0": {"name":"达克莱伊","weight_units":505,"evolution_targets":[]},
	"492:0": {"name":"谢米","weight_units":21,"evolution_targets":[]},
	"493:0": {"name":"阿尔宙斯","weight_units":3200,"evolution_targets":[]},
	"495:0": {"name":"藤藤蛇","weight_units":81,"evolution_targets":["Servine"]},
	"496:0": {"name":"青藤蛇","weight_units":160,"evolution_targets":["Serperior"]},
	"497:0": {"name":"君主蛇","weight_units":630,"evolution_targets":[]},
	"497:1": {"name":"异色君主蛇","weight_units":630,"evolution_targets":[]},
	"498:0": {"name":"暖暖猪","weight_units":99,"evolution_targets":["Pignite"]},
	"499:0": {"name":"炒炒猪","weight_units":555,"evolution_targets":["Emboar"]},
	"500:0": {"name":"炎武王","weight_units":1500,"evolution_targets":[]},
	"501:0": {"name":"水水獭","weight_units":59,"evolution_targets":["Dewott"]},
	"502:0": {"name":"双刃丸","weight_units":245,"evolution_targets":["Samurott","Samurott-Hisui"]},
	"503:0": {"name":"大剑鬼","weight_units":946,"evolution_targets":[]},
	"650:0": {"name":"哈力栗","weight_units":90,"evolution_targets":["Quilladin"]},
	"651:0": {"name":"胖胖哈力","weight_units":290,"evolution_targets":["Chesnaught"]},
	"652:0": {"name":"布里卡隆","weight_units":900,"evolution_targets":[]},
	"653:0": {"name":"火狐狸","weight_units":94,"evolution_targets":["Braixen"]},
	"654:0": {"name":"长尾火狐","weight_units":145,"evolution_targets":["Delphox"]},
	"655:0": {"name":"妖火红狐","weight_units":390,"evolution_targets":[]},
	"656:0": {"name":"呱呱泡蛙","weight_units":70,"evolution_targets":["Frogadier"]},
	"657:0": {"name":"呱头蛙","weight_units":109,"evolution_targets":["Greninja"]},
	"658:0": {"name":"甲贺忍蛙","weight_units":400,"evolution_targets":[]},
	"658:2": {"name":"小智版甲贺忍蛙","weight_units":400,"evolution_targets":[]},
	"700:0": {"name":"仙子伊布","weight_units":235,"evolution_targets":[]},
	"722:0": {"name":"木木枭","weight_units":15,"evolution_targets":["Dartrix"]},
	"723:0": {"name":"投羽枭","weight_units":160,"evolution_targets":["Decidueye","Decidueye-Hisui"]},
	"724:0": {"name":"狙射树枭","weight_units":366,"evolution_targets":[]},
	"725:0": {"name":"火斑喵","weight_units":43,"evolution_targets":["Torracat"]},
	"726:0": {"name":"炎热喵","weight_units":250,"evolution_targets":["Incineroar"]},
	"727:0": {"name":"炽焰咆哮虎","weight_units":830,"evolution_targets":[]},
	"728:0": {"name":"球球海狮","weight_units":75,"evolution_targets":["Brionne"]},
	"729:0": {"name":"花漾海狮","weight_units":175,"evolution_targets":["Primarina"]},
	"730:0": {"name":"西狮海壬","weight_units":440,"evolution_targets":[]},
	"810:0": {"name":"敲音猴","weight_units":50,"evolution_targets":["Thwackey"]},
	"811:0": {"name":"啪咚猴","weight_units":140,"evolution_targets":["Rillaboom"]},
	"812:0": {"name":"轰擂金刚猩","weight_units":900,"evolution_targets":[]},
	"813:0": {"name":"炎兔儿","weight_units":45,"evolution_targets":["Raboot"]},
	"814:0": {"name":"腾蹴小将","weight_units":90,"evolution_targets":["Cinderace"]},
	"815:0": {"name":"闪焰王牌","weight_units":330,"evolution_targets":[]},
	"816:0": {"name":"泪眼蜥","weight_units":40,"evolution_targets":["Drizzile"]},
	"817:0": {"name":"变涩蜥","weight_units":115,"evolution_targets":["Inteleon"]},
	"818:0": {"name":"千面避役","weight_units":452,"evolution_targets":[]},
	"863:0": {"name":"喵头目","weight_units":280,"evolution_targets":[]},
	"865:0": {"name":"葱游兵","weight_units":1170,"evolution_targets":[]},
	"900:0": {"name":"劈斧螳螂","weight_units":890,"evolution_targets":[]},
	"979:0": {"name":"弃世猴","weight_units":560,"evolution_targets":[]},
}


static func _row_for_species(species: Dictionary) -> Dictionary:
    if species.is_empty():
        return {}
    var key := "%d:%d" % [int(species.get("id", 0)), int(species.get("form", 0))]
    if not SPECIES_DATA_BY_FORM.has(key):
        return {}
    var row: Dictionary = SPECIES_DATA_BY_FORM[key]
    if String(species.get("name", "")) != String(row.get("name", "")):
        return {}
    return row


## Returns the base species weight in 0.1 kg integer units. Unknown IDs, forms,
## or mismatched local form names return 0.
static func weight_units(species: Dictionary) -> int:
    return int(_row_for_species(species).get("weight_units", 0))


## Applies active weight modifiers: Heavy/Light Metal first, then Float Stone.
## The final effective weight never falls below 0.1 kg.
static func adjust_weight_units(base_units: int, ability_id: int, has_floatstone: bool) -> int:
    if base_units <= 0:
        return 0
    var result := base_units
    if ability_id == HEAVY_METAL_ABILITY_ID:
        result *= 2
    elif ability_id == LIGHT_METAL_ABILITY_ID:
        result = maxi(MIN_WEIGHT_UNITS, floori(result / 2.0))
    if has_floatstone:
        result = maxi(MIN_WEIGHT_UNITS, floori(result / 2.0))
    return result


## Uses fighter.species as it exists now. Transform updates this property and
## copies the active ability while the original held item stays on the holder.
static func effective_weight_units(fighter: Variant) -> int:
    if fighter == null or not is_instance_valid(fighter):
        return 0
    var raw_species: Variant = fighter.get("species")
    if not raw_species is Dictionary:
        return 0
    var base_units := weight_units(raw_species)
    if base_units <= 0:
        return 0
    var ability_id := int(fighter.get("ability_id"))
    var has_floatstone := HeldItems.effective_id(fighter) == "floatstone"
    return adjust_weight_units(base_units, ability_id, has_floatstone)


## Lists direct supported local targets from roster.gd and EVOLUTION_DESCENDANTS.
## Form-constrained descendant edges are checked against the local parent name.
static func evolution_candidates(species: Dictionary) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if species.is_empty():
        return result
    var parent_id := int(species.get("id", 0))
    var seen := {}

    var declared_targets: Array[int] = []
    var evolves_to := int(species.get("evolves_to", 0))
    if evolves_to > 0:
        declared_targets.append(evolves_to)
    var declared: Variant = species.get("evolutions", [])
    if declared is Array:
        for raw_target: Variant in declared:
            if not raw_target is Dictionary:
                continue
            var target_id := int(raw_target.get("id", raw_target.get("species_id", 0)))
            if target_id > 0 and target_id not in declared_targets:
                declared_targets.append(target_id)

    for target_id in declared_targets:
        var has_known_child := false
        for child: Dictionary in Roster.all():
            if int(child.get("id", 0)) != target_id or int(child.get("evolves_from", -1)) != parent_id:
                continue
            has_known_child = true
            if _parent_form_matches(species, child):
                _append_candidate(result, seen, child)
        if not has_known_child:
            _append_candidate(result, seen, {"id": target_id, "form": 0, "name": "", "source": "declared"})

    for child: Dictionary in Roster.all():
        if int(child.get("evolves_from", -1)) != parent_id:
            continue
        if _parent_form_matches(species, child):
            _append_candidate(result, seen, child)
    return result


## The pinned Showdown Pokedex evos field is the complete source for whether the
## exact mapped form can evolve. Unmapped or mismatched forms stay unknown.
static func evolution_qualification(species: Dictionary) -> Dictionary:
    var row := _row_for_species(species)
    if row.is_empty():
        return {"status": "unknown", "targets": [], "source_targets": [], "reason": "无法核实该形态"}
    var source_targets: Array = row.get("evolution_targets", [])
    var status := "eligible" if not source_targets.is_empty() else "ineligible"
    var reason := "" if status == "eligible" else "本地形态资料没有后续进化"
    return {
        "status": status,
        "targets": evolution_candidates(species),
        "source_targets": source_targets.duplicate(),
        "reason": reason,
    }


static func can_evolve(species: Dictionary) -> bool:
    return String(evolution_qualification(species).get("status", "unknown")) == "eligible"


static func _append_candidate(result: Array[Dictionary], seen: Dictionary, candidate: Dictionary) -> void:
    var key := "%d:%d" % [int(candidate.get("id", 0)), int(candidate.get("form", 0))]
    if seen.has(key):
        return
    seen[key] = true
    result.append(candidate.duplicate(true))


static func _parent_form_matches(parent: Dictionary, child: Dictionary) -> bool:
    var required := String(child.get("evolution_parent_form", "")).strip_edges()
    if required.is_empty():
        return true
    var parent_name := String(parent.get("name", "")).strip_edges()
    var parent_form := int(parent.get("form", 0))
    if required == "关都形态前身":
        return int(parent.get("id", 0)) == 79 and parent_form == 0 and parent_name == "呆呆兽"
    var exact_required_name := required.trim_prefix("必须是").strip_edges()
    return not exact_required_name.is_empty() and parent_name == exact_required_name
