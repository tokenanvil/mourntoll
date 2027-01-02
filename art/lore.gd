extends RefCounted

const Journey = preload("res://game/journey.gd")
const Descent = Journey.Descent
const Dungeon = Journey.Dungeon
const Expedition = Dungeon.Expedition
const Story = Dungeon.TombStory
const Inscription = preload("res://art/inscription.gd")
const ItemLore = preload("res://art/item_lore.gd")

const MEMORIES := {
	"candle": "Als das Wasser kam, zeigte Mara den Männern mit meiner Kerze den Weg zur Treppe. Oben las einer die Namen von der Schichtliste ab. Alle hatten geantwortet. Nur Mara zählte weiter. Dann rief sie meinen Namen. Ich war sieben. Auf der Liste stand ich ja gar nicht.",
	"ladle": "Veit zeigte mir in seiner Kelle einen Splitter aus dem Riss in der Glocke. Er sah aus wie brauner Zucker. Da hörten wir unter den Eimern ein Pfeifen. Veit pfiff das Bäckerlied dazu. Dann schoss Wasser aus den Fugen. Jetzt wusste ich, was da gepfiffen hatte. Das Wasser hatte die Luft durch die Ritzen gepresst.",
	"tongs": "Ein Balken war vom Glockengerüst gefallen und klemmte im Schieber. Ilse und Veit rissen mit der Zange den eisernen Beschlag herunter. Das Holz saß immer noch fest. Sie konnten den Zufluss aus der Bucht nicht mehr schließen. Da liefen die beiden zur Winde, um das Wasser herauszuschöpfen.",
	"chain": "Mein Fuß steckte zwischen zwei Bohlen. Das Wasser stand mir bis zum Kinn. Jon band sich die Kette vom Kran um den Bauch und kroch zu mir. Unter Wasser fand er die Schnalle an meinem Schuh. Als sie aufging, war ich frei. Ich hab den ganzen Weg hinauf nach dem Schuh geschrien. Mutter hatte ihn mir erst am Montag gekauft.",
}

const BRIDGE := """Jara legt eine Leiter an den Pfosten. Im Wasser brennen zwei Lichter.

Jara   „Dein Vater hat drei Pfennige die Woche dafür gekriegt.“
Odo   „Die hab ich gekriegt.“
Jara   „Und wer hat die Lampen angezündet?“
Odo   „Arnt. Am Abend nach seiner Beerdigung stand er wieder hier. Ich wollte ihn noch einen Winter haben.“
Jara   „Dreiundzwanzig, Odo.“

Er steigt auf die Leiter. Jara hält sie unten fest."""

const FIRST_TOLL := """Odo fährt über fünf kleine Abdrücke im Salz am Hammerstiel.

„Jon hat meinem Vater das Leben gerettet. Als Ketil für die vier läutete, sollte Arnt vom Kai aus mit dem Hammer antworten. Seine Mutter hielt ihm den Arm fest.

Jetzt sind die hundert Jahre aus dem Kaufbrief um. Gestern hab ich den Hammer aus seinem kleinen Rockärmel gewickelt. Als ich damit auf die Platte im Wasser schlug, konnte ich für einen Atemzug bis auf den Grund sehen.“"""

const APPLES := """Im Riss der Glocke steckte ein Zettel. Ragnas Tochter hält ihn gegen das Licht.

„Weißer Klarapfel, Roter Herbstkalvill, Graue Renette. Mein Großvater wollte einen Garten. Ketil hat die Sorten für meine Mutter aufgeschrieben.“"""

const LAMP := """Der Pfosten steht eine Handbreit neben dem alten Loch. Am Haken hängt eine einzige Laterne.

In der Pfütze brennen zwei Lichter. Eins tanzt unter der Flamme, das andere unter dem leeren Loch.

Im Glas der Westlaterne steht ein Daumenabdruck aus Salz."""

const SHADOWS := {
	Expedition.FEN: """Der Moorhirsch senkt den Kopf und frisst. Seine Schelle bleibt stumm.

Im Wasser nimmt er noch einmal Anlauf. Das Geweih trifft das Mühlrad genau an der alten Kerbe. Der Hirsch am Ufer kaut weiter.""",
	Expedition.FROST: """Am kleinsten Grab ist der Schnee unter den Krallen des Eisuhus geschmolzen.

Im Blauen Dom breitet sein Schatten die Flügel aus. Der Reif zieht dieselbe Spur wie gestern, bis an die Stelle, wo ihm eine Feder fehlt.""",
	Expedition.GROVE: """Der Nachtpfau begleitet Odo mit der Laterne heim. Als Odo das Licht ausbläst, bleiben zwei Augen über seiner Schulter stehen.

In der Purpurkrone schlägt der Schatten des Falters weiter mit den Flügeln. Auf der Hellebarde unter dem Baum liegt ein Fingerbreit Staub.""",
}

# Die Beobachtungen bleiben auch nach dem Einsammeln der Bücher lesbar.
const TRACES := [
	{
		Dungeon.ENTRY: {"Am Salzdamm": """Ein Lederriemen hält den Unterkiefer der Knochenwache am Helm. Die Schnalle ist neu. Jemand hat diesen Toten für den Dienst hergerichtet.

In der Wand stecken zwei Pfeile. Eine kurze weiße Feder, eine lange braune. So kennzeichneten die Hornschützen vom Salzdamm ihre Pfeile. Der Krieg ist seit Generationen vorbei."""},
		Dungeon.EXIT: {"Das Ofenbuch": """Zwischen den Steinen liegt ein Blatt aus dem Lehrbuch der Gießer. Vor der offenen Ofentür steht ein Junge in den Flammen. Hinter einer Mauer sind ein Eimer und zwei herrenlose Schuhe zu sehen.

Gegen das Licht erkennst du, wo der Lehrling ursprünglich stand. Jemand hat ihn hinter der Mauer weggeschabt und mitten ins Feuer gezeichnet."""},
	},
	{
		Dungeon.ENTRY: {"Die Straße im Fels": """Durch einen Spalt im Boden siehst du eine Straße tief unter dem Stollen. Die Decke ist eingebrochen. Ein Steintroll stemmt die größte Platte mit beiden Händen hoch.

Zwischen seinen Beinen schieben Grubengnome ihre Karren hindurch. Am letzten Rad schleift eine Wolldecke. Der Troll hebt einen Fuß, um sie vorbeizulassen."""},
		Dungeon.EXIT: {"Siebzehn Eier": """Als der Kantor zu singen anfing, stellte ein Grubengnom seine Schüssel ab und zog ein Messer. Ein heller Faden verband ihn mit dem Sänger. Solange der Ton hielt, prallte jeder Hieb an dem Kleinen ab.

Jetzt ist es still. In der Schüssel liegen siebzehn Eier, jedes einzeln in Stroh gewickelt. Er hatte noch Zeit gefunden, die Schüssel aus dem Weg zu schieben."""},
	},
	{
		Dungeon.ENTRY: {"Der Kaufbrief": """Unter dem Ofenrost liegt eine Abschrift des Kaufbriefs für die Grube. Neben der ältesten Unterschrift hat Ivo zwei Daten vermerkt.

Das erste steht auf dem Grabstein des Käufers. Das zweite ist der Tag, an dem er hier unterschrieb. Da lag er schon seit Jahren auf dem Friedhof.

Der Vampir vor dem Ofen trug denselben Namen auf seinem Siegelring."""},
		Dungeon.EXIT: {"Am Glockentor": """Ein Fetzen Segeltuch hängt am Halsband des Hetzers. Er passt genau in den Riss in der Plane des Karrens.

Darunter liegen die langen Spieße vom Salzdamm und ein Bündel Pfeile für die Ascheschützen. Als du einen Spieß anhebst, kommt eine Hand mit hoch. Die Knochen sind mit frischem Draht um den Schaft gebunden."""},
	},
]


static func inscription(id: String) -> Dictionary:
	return {Inscription.nameplate(id): "%s\n\nArnt, damals sieben Jahre alt\n„%s“" % [
		Inscription.CAPTIONS[id].line, MEMORIES[id]]}


static func well(journey: Journey) -> Dictionary:
	if not journey.completed:
		return {
			"Auf den Stufen": """Seit hundert Jahren hängt im Dorf keine Glocke mehr. Trotzdem hat es letzte Nacht geläutet. Beim ersten Schlag brach der Rand des Brunnens ein. Darunter kam eine Treppe zum Vorschein.

Auf den Stufen liegt feiner Bronzestaub. Odo reibt sich die Hände am Mantel ab. Derselbe Staub glitzert in seinen Handflächen.""",
			"Der Totenzoll": """Starb einer auf See, ruderten seine Hände im Salzwasser weiter, bis ein Lebender seinen Platz einnahm. Dafür legten die Schiffe hier an. Der Glöckner rief den Toten beim Namen und schlug die Glocke. Wer das Ruder übernahm, antwortete mit einem Hammerschlag auf eine Bronzeplatte.

Für jede Ablösung zahlte der Schiffer eine Münze. Im Hafenbuch hieß diese Abgabe „Mourntoll“. Ein Kartenzeichner hielt das für den Namen des Dorfs.""",
		}
	var names := PackedStringArray()
	for id: String in Descent.INSCRIPTIONS:
		names.append(Inscription.nameplate(id))
	var pages := {
		"Die Ablösung": """%s
%s

Die vier hielten die Winde in Gang, bis alle anderen aus dem Stollen waren. Im Salz ging die Arbeit der Toten weiter. Hundert Jahre lang schöpften ihre Eimer das Wasser aus unseren Äckern.

Ketil starb beim Ruf zur Ablösung. Odo hat ihm endlich geantwortet. Du hast die Tafel heraufgebracht.

Jetzt greifen Jara, Enna, Raban und Odo ans Holz. Die Eimer stehen still. Auf der Wiese schwimmt der erste Zaun.""" % [
			names[0] + "\t" + names[1], names[2] + "\t" + names[3]],
		"Der Apfelzettel": APPLES,
		"Die Westbrücke": BRIDGE,
		"Der erste Schlag": FIRST_TOLL,
	}
	for id: String in Descent.INSCRIPTIONS:
		if id in journey.inscriptions:
			pages.merge(inscription(id))
	return pages


static func bridge(completed: bool) -> Dictionary:
	var pages := {"Die Westlaterne": LAMP}
	if completed:
		pages["Die Westbrücke"] = BRIDGE
	return pages


static func resident(who: String, journey: Journey) -> Dictionary:
	match who:
		"Odo": return _odo(journey)
		"Jara": return _jara(journey)
		"Ivo": return _ivo(journey)
		"Raban": return _raban(journey.completed)
		"Enna": return _enna(journey.completed)
	return {}


static func _odo(journey: Journey) -> Dictionary:
	var done := journey.completed
	var pages := {}
	if done:
		pages["Der erste Schlag"] = FIRST_TOLL
		pages["Die Westbrücke"] = BRIDGE
		pages["Der Docht"] = """„Ich hab die Hand aufs Glas gelegt. Draußen meine, drinnen seine. Ich hab meinen Vater zum ersten Mal Arnt genannt.

‚Arnt, die Westbrücke mach ich heute.‘

Weißt du, was ich längst vergessen hatte? Wie scheußlich so ein Docht schmeckt, wenn man ihn zwischen die Lippen nimmt.“"""
	else:
		pages["Der Pfosten"] = """„Der Pfosten steht jetzt eine Handbreit weiter links. Ich war dabei, wie Jara ihn versetzt hat.“

Odo zieht einen Faden aus dem Ärmel.

„Ich weiß, wo das zweite Licht bleibt. Aber frag mich heut nicht, wer’s anzündet.“"""
	pages["Ein freier Sonntag"] = """„Mein Vater konnte noch das Lied, nach dem die Hauer im Kreis gingen. Am Sonntag mussten sie still sein. Einer legte das Ohr an die Wand und horchte, wo das Wasser kam.

Die Herren brachten Tote an die Winde. Die kannten keinen Sonntag mehr. Darum ging der Krieg.“"""
	if Expedition.GROVE in journey.freed:
		pages["Die Purpurkrone"] = SHADOWS[Expedition.GROVE]
	return pages


static func _jara(journey: Journey) -> Dictionary:
	var done := journey.completed
	var pages := {}
	pages["Im Mehlsack"] = ("„Vier Kornblumen im Mehl. Ich hab sie Odo ans Bett gestellt. Ein Schnapsglas voll Wasser hat gereicht. Vom Fenster aus seh ich, wie drüben das ganze Feld absäuft.“"
		if done else "„Greif in den Sack. Zwischen den Körnern. Fühlst du die Zähne? Jetzt schau mal, wie fest die Bremse am Rad sitzt.“")
	pages["Unter der Bank"] = """Zwei Paar nackte Füße sind in den Balken unter der Bank geschnitzt.

„Fenja und Menja haben längst aufgehört zu mahlen. Leg dein Ohr auf die Bank. Wer stemmt denn da noch die Füße gegen das Holz?“"""
	if Story.RILL in journey.keepsakes:
		pages["Das Handbecken"] = """Jara fährt mit der Fingerspitze durch den Salzrand am Handbecken.

„Hier hat Hinrik dem kleinen Arnt den Staub aus den Augen gewaschen. Vom Meißeln. Die Schale war damals schon zu schwer für ihn.

Wie viele von seinen kleinen Händen hätten da wohl nebeneinander Platz gehabt?“"""
	if Expedition.FEN in journey.freed:
		pages["Der Faulgrund"] = SHADOWS[Expedition.FEN]
		pages["Die zwei Ufer"] = ("„Unter den zwölf Häusern im Osten steht das Wasser. Im Westen steht unser Winterkorn. Ein Ufer krieg ich trocken. Wo fangen wir an?“"
			if done else "„Im Schlamm am Westufer stecken Halme vom Winterkorn. Drüben im Osten hab ich den Beschlag einer Haustür rausgefischt.“")
	return pages


static func _ivo(journey: Journey) -> Dictionary:
	var done := journey.completed
	var pages := {}
	pages["Am Schlehdorn"] = ("„Die Triebe stehen schon einen Finger breit vor. Morgen mess ich wieder.“"
		if done else "„Vier Stümpfe am Dorn. Such die Schnittflächen. Ich finde keine.“")
	pages["An der Kapelle"] = """In einer großen Muschelschale liegt ein verknoteter Leinenstreifen.

„Lazarus kam aus dem Grab, wie man ihn hineingelegt hatte. Gebunden an Händen und Füßen. Die Knoten mussten die Nachbarn lösen. Gib her, ich zeig dir, wie.“"""
	pages["Die Fischhütte"] = """„Sölva hatte ihrer toten Tochter vor Zeugen gute Reise gewünscht. Hallveig gab ihr noch einen Kuss. Das Messer in der Fischhütte schnitt weiter. Als ihnen die Fische ausgingen, schnitt es in den Tisch.

Erst als Sölva die Finger in die Kerbe legte und sagte, den Rest schneide sie, fiel es um.

Was meinst du, wer an dem Tag den Abfall rausgetragen hat? Der Priester. In meiner Abschrift hat er das weggelassen.“"""
	if Story.NICHE in journey.keepsakes:
		pages["Der Abdruck"] = "Ivo hält den Abdruck schräg ins Licht. „Wer Licht teilt, findet heim.“\n\n„Die krumme Flamme hier kenn ich. Arnts erste Arbeit. Siehst du die beiden Striche daneben? Dreimal hat er ansetzen müssen.“"
	if Expedition.FROST in journey.freed:
		pages["Der Blaue Dom"] = SHADOWS[Expedition.FROST]
	return pages


static func _raban(done: bool) -> Dictionary:
	var pages := {}
	pages["Die Waage"] = ("„Siehst du den Doppelstrich am E? Da ist Ketil der Meißel verrutscht. Odo hat die Tafel an die beiden Haken gehängt, an denen wir letztes Jahr die Gänse gewogen haben.“"
		if done else "„Der Vogel auf der Waage? Für ein Viertelpfund ist er einen Schnabel zu schwer.“")
	pages["Der Bronzevogel"] = """Auf der Waage steht ein schwerer Vogel. Im Schnabel hält er einen Tropfen.

„Um Baldr hat sogar das Eisen geweint. Ilse hat als Kind wissen wollen, was der arme Kerl der einzigen Frau getan hat, die nicht mitweinte.“"""
	if done:
		pages["Die offene Form"] = "„Für den Antrieb fehlen mir noch Zähne. Ilses offene Gussform liegt bei der Rüstung in der Grabkammer der Glutgießerei. Und am Glockentor brauchen die Zimmerleute freie Bahn. Die fangen am zweiten Schacht an.“"
	return pages


static func _enna(done: bool) -> Dictionary:
	var pages := {}
	pages["Die Rechnung"] = ("„Elf Wochen war die Brücke fort. Das macht dreiunddreißig Pfennige. Für die Zeit, in der sie draußen auf dem Meer getrieben ist. Jetzt rechne mal den Rest aus.“"
		if done else "„Von dem Lohn für zwei Brücken kann ein Mann gut leben.“")
	pages["Der leere Ärmel"] = """Zwischen den Ballen hängt ein Mantel mit einem Ärmel. Die Naht an der anderen Schulter ist mit einem einzigen Faden geheftet.

„Guðrún hat den anderen dem toten Diakon von Myrká im Grab gelassen. Ich kann dir einen annähen. Aber dann zahlst du den ganzen Preis.“"""
	if done:
		pages["Das Winterkorn"] = """Enna zieht eine nasse Ähre durchs Knopfloch.

„Sein Haus hat Odo noch. Den Stall und das Boot haben wir ihm abgenommen. Die Anteile an der Fähre auch. Fürs Erste reicht das zum Kornkauf.“

Sie zieht die Ähre wieder heraus. Die Körner fallen ihr in den Schoß."""
	return pages


static func solution(id: String) -> String:
	if id == Story.RILL:
		return "Rinne gelöst · Nach der Heimkehr weiß Jara mehr über die Schale."
	return "Nische gelöst · Nach der Heimkehr zeigt dir Ivo den Abdruck."


static func _book(run: Descent) -> String:
	for item: Descent.Loot in run.ground():
		if item.slot == Descent.Loot.BOOK:
			return item.spell
	return ""


static func room_title(run: Descent) -> String:
	if run.arena or run.finished() or run.guarded():
		return ""
	if run.shaft_story:
		return "Zweiter Schacht"
	if run.plan.mill:
		return "An den Ufern"
	if run.plan.expedition in Expedition.IDS:
		return "Im Schatten" if run.current == Dungeon.EXIT else ""
	if run.current == Dungeon.CACHE and run.plan.story and run.plan.story.solved():
		return "Handbecken" if run.plan.story.id == Story.RILL else "Abdruck"
	if run.current == Dungeon.CHAMBER and run.completed:
		return "Ketils Spur"
	if TRACES[run.depth].has(run.current):
		return "Spuren" if _book(run).is_empty() else "Spuren und Buch"
	return ""


static func room(run: Descent) -> Dictionary:
	if room_title(run).is_empty():
		return {}
	if run.shaft_story:
		var level := run.shaft_story.level
		return {Descent.ShaftBook.title(level): Descent.ShaftBook.intro(level)}
	if run.plan.mill:
		return {"Am Westufer": "Zwischen den Zähnen des Rechens stecken Halme. Jara bricht einen auf. Die Körner sind noch weich.\n\n„Damit wollten wir durch den Winter kommen.“",
			"Am Ostufer": "Ein eiserner Türbeschlag. An einem der Nägel hängt noch Birkenholz.\n\n„Zwölf Häuser stehen da drüben. Der Schmied hat die Angeln für alle zwölf gemacht.“"}
	if run.plan.expedition in Expedition.IDS:
		return {"Was zurückbleibt": SHADOWS[run.plan.expedition]}
	if run.current == Dungeon.CACHE:
		if run.plan.story.id == Story.RILL:
			return {"In der Schale": "Der Salzrand löst sich im Wasser. Auf dem Boden der Schale kommt ein kleiner Handabdruck zum Vorschein. Der Daumen reicht kaum bis zum Rand.\n\n" + solution(Story.RILL)}
		return {"Im Licht": "„Wer Licht teilt, findet heim.“\n\nDie Flamme ist schief. Links davon hat jemand zwei kurze Striche in den Stein geritzt.\n\n" + solution(Story.NICHE)}
	if run.current == Dungeon.CHAMBER:
		var ketil := "Auf der Rückseite der Tafel steht sein Name. Ketil, der letzte Glöckner. Er starb, als er zur Ablösung der vier an der Winde läutete."
		if run.plan.version < Dungeon.FINAL_ARENA:
			return {"Unter der Glocke": ketil}
		return {"Unter der Glocke": """Eine Rille im Boden, gerade breit genug für einen Stiefel. Sie führt immer im selben Bogen unter die Glocke. Hier hielt der Erzgießer nach dem zweiten Hieb inne.

%s

In der Rille steckt noch ein Nagel aus seinem Absatz.""" % ketil}
	var pages := {}
	var book := _book(run)
	if book:
		pages[Descent.Spells.NAMES[book]] = ItemLore.NOTES[book]
	pages.merge(TRACES[run.depth][run.current])
	return pages
