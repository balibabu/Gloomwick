class_name Districts
extends RefCounted

const NAMES: Array[String] = ["Lantern Square", "Market Row", "Drowned Gardens", "Bell Yard", "Bell Tower"]
const TILE := 16

const MAPS: Array[String] = [
	"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTT\n" +
	"THHHHHH......TT......HHHHHH..T\n" +
	"THHHHHH..............HHHHHH..T\n" +
	"TWWDWWW..............WWDWWW..T\n" +
	"T..,...................,.....T\n" +
	"T..,,,,,,,,,,,,,,,,,,,,,,,...T\n" +
	"T..,......,..........,.......T\n" +
	"T..,..N...,....L.....,...m...T\n" +
	"T.P,,,,,,,,,,,,,,,,,,,,,,,,,,G\n" +
	"T.........,..........,.......T\n" +
	"T..FFFF...,..........,...m...T\n" +
	"T..F..F...,..........,.......T\n" +
	"T..F.oF...,.....RR...,.......T\n" +
	"T..F......,..................T\n" +
	"T.........,......T.....TT....T\n" +
	"T...TT....,.............T....T\n" +
	"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
	"##############################\n" +
	"#HHHHH,,HHHHHHH,,,HHHHHH,,,,,#\n" +
	"#HHHHH,,HHHHHHH,m,HHHHHH,,L,,#\n" +
	"#WWDWW,,WWWDWWW,,,WWDWWW,,,,,#\n" +
	"#,,,,,,,,,,,,,,,,,,,,,,,,,m,,#\n" +
	"#,,,,,,L,,,,,,,,,,,,,,,,,,,,,#\n" +
	"#HHHH,,,HHHHH,,,HHHHH,,,HHHHH#\n" +
	"#WDWW,m,WWDWW,,,WWDWW,,,WWDWW#\n" +
	"#,P,,,,,,,,,,,,,,,,,,,,,,,,,,#\n" +
	"#,,,,,,,,,,,,,,h,,,,,,,,,,,,,#\n" +
	"#HHHHH,,,HHHHHH,,,HHHHH,,,HHH#\n" +
	"#WWDWW,m,WWDWWW,o,WDWWW,m,WDW#\n" +
	"#,,,,,,,,,,,,,,,,,,,,,,,,,,,,#\n" +
	"#,,m,,,,,,,,,,,,,,L,,,,,,,,,,#\n" +
	"#,,,,,,,,,,,,m,,,,,,,,,,,m,,,#\n" +
	"#,,,,,,,,,,,,,,,,,,,,,,,,,,,,#\n" +
	"##########################G###",
	"##############################\n" +
	"#..........~~~..........P....#\n" +
	"#.TT.......~~~..TT....,,,....#\n" +
	"#.T...L....~~~....h...,......#\n" +
	"#..........===,,,,,,,,,..m...#\n" +
	"#...h......~~~.......,.......#\n" +
	"#~~~~~==~~~~~~~~~~~~=~~~~~~~~#\n" +
	"#~~~~~==~~~~~~~~~~~~=~~~~~~~~#\n" +
	"#.....,,.....R......,,.......#\n" +
	"G,,,,,,,..m......m..,,....h..#\n" +
	"#.....,......TT.....,,.......#\n" +
	"#..o..,.............,,...L...#\n" +
	"#.....,....~~~~.....,,.......#\n" +
	"#..m..,....~~~~..h..,,....m..#\n" +
	"#.....,,,,,,,,,,,,,,,,,......#\n" +
	"#.......L......m.........+...#\n" +
	"##############################",
	"##############G###############\n" +
	"#............,,,.............#\n" +
	"#..s.........,,,..........s..#\n" +
	"#..FFFF......,,,......FFFF...#\n" +
	"#..F..L..h...,,,...h..L..F...#\n" +
	"#..F.........,,,.........F...#\n" +
	"#......m.....,,,.....m.......#\n" +
	"#,,,,,,,,,,,,,,,,,,,,,,,,,,,,#\n" +
	"#,,,,,,,,,,,,,,,,,,,,,,,,,,P,#\n" +
	"#....TT......,,,......TT.....#\n" +
	"#....TT..m...,,,...m..TT.....#\n" +
	"#............,,,.............#\n" +
	"#..R......h..,,,..........R..#\n" +
	"#......o.....,L,.....+.......#\n" +
	"#..FFFF......,,,......FFFF...#\n" +
	"#.....s......,,,.............#\n" +
	"##############################",
	"####################\n" +
	"#__________________#\n" +
	"#_z______B_______z_#\n" +
	"#__________________#\n" +
	"#__________________#\n" +
	"#__________________#\n" +
	"#__________________#\n" +
	"#_z______________z_#\n" +
	"#________P_________#\n" +
	"####################",
]

static func rows(index: int) -> PackedStringArray:
	return MAPS[index].split("\n")

static func size(index: int) -> Vector2i:
	var map_rows := rows(index)
	return Vector2i(map_rows[0].length(), map_rows.size())

static func at(index: int, cell: Vector2i) -> String:
	var map_rows := rows(index)
	if cell.y < 0 or cell.y >= map_rows.size() or cell.x < 0 or cell.x >= map_rows[0].length():
		return "#"
	return map_rows[cell.y][cell.x]

static func is_solid_char(ch: String) -> bool:
	return ch == "#" or ch == "T" or ch == "R" or ch == "F" or ch == "H" or ch == "W" or ch == "D"

static func is_water_char(ch: String) -> bool:
	return ch == "~"

static func blocks_walking(ch: String) -> bool:
	return is_solid_char(ch) or is_water_char(ch)

static func world_size(index: int) -> Vector2:
	var s := size(index)
	return Vector2(s.x * TILE, s.y * TILE)

static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE / 2.0)
