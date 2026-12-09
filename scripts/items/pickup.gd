class_name Pickup
extends Area2D
## Recompensa en el suelo: créditos, café, bono de estabilidad u objeto.
## Créditos, café y bonos se recogen al tocarlos. Desde la Fase 7B, los OBJETOS
## y todo lo que se compra se recogen con la tecla E (acción "interact").
## Con price > 0 es un producto de la Cafetería: se compra al tocarlo si
## alcanzan los créditos (si no, avisa una vez hasta que el jugador se aparte).
## Comprueba el solapamiento cada fotograma (y no solo al entrar), para que un
## café pisado con la estabilidad llena se pueda recoger después de recibir daño.

signal collected
## El jugador lo tocó pero no le alcanzan los créditos.
signal purchase_refused(price: int)

enum Kind { CREDITS, COFFEE, ITEM, STABILITY_UP }

## Fase 7B: los objetos y las compras piden pulsar E. Las pruebas antiguas lo
## desactivan para seguir recogiendo al tocar.
static var require_interact: bool = true

@export var kind: Kind = Kind.CREDITS
@export var amount: int = 1
## Solo para kind = ITEM.
@export var item: ItemData
## Precio en créditos (0 = gratis).
@export var price: int = 0

@onready var credits_visual: Node2D = $CreditsVisual
@onready var coffee_visual: Node2D = $CoffeeVisual
@onready var item_visual: Node2D = $ItemVisual
@onready var item_label: Label = $ItemLabel
@onready var price_label: Label = $PriceLabel

var _time: float = 0.0
var _taken: bool = false
var _refused_shown: bool = false
var _touching_player: Player = null
var _hint: RichTextLabel
var _hint_source: String = ""
var _bonus_visual: Polygon2D


func _ready() -> void:
	credits_visual.visible = kind == Kind.CREDITS
	coffee_visual.visible = kind == Kind.COFFEE
	item_visual.visible = kind == Kind.ITEM
	item_label.visible = kind == Kind.ITEM
	if kind == Kind.ITEM and item:
		item_label.text = item.display_name
		item_visual.modulate = item.color
		var icon := item.get_icon()
		if icon:
			# Fase 8B: el ícono del objeto sobre el pedestal (sin el rombo).
			item_visual.modulate = Color.WHITE
			for part in ["Gem", "Shine"]:
				var node := item_visual.get_node_or_null(part) as CanvasItem
				if node:
					node.visible = false
			var sprite := Sprite2D.new()
			sprite.name = "Icon"
			sprite.texture = icon
			sprite.position = Vector2(0, -3)
			item_visual.add_child(sprite)
	price_label.visible = price > 0
	price_label.text = "%d créditos" % price
	if kind == Kind.STABILITY_UP:
		_bonus_visual = Polygon2D.new()  # corazón de estabilidad (provisional)
		_bonus_visual.color = Color(1.0, 0.35, 0.45)
		_bonus_visual.polygon = PackedVector2Array([Vector2(0, 7), Vector2(-7, 0), Vector2(-7, -4), Vector2(-4, -7),
				Vector2(0, -4), Vector2(4, -7), Vector2(7, -4), Vector2(7, 0)])
		add_child(_bonus_visual)
	# Fase 8A: caja pequeña con la tecla dibujada y la descripción del objeto.
	_hint = RichTextLabel.new()
	_hint.bbcode_enabled = true
	_hint.fit_content = true
	_hint.scroll_active = false
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("normal_font_size", 9)
	_hint.add_theme_color_override("default_color", Color(1, 1, 1))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.88)
	box.border_color = Color(1, 1, 1)
	box.set_border_width_all(1)
	box.content_margin_left = 5
	box.content_margin_right = 5
	box.content_margin_top = 2
	box.content_margin_bottom = 3
	_hint.add_theme_stylebox_override("normal", box)
	_hint.position = Vector2(-90, 24)
	_hint.size = Vector2(180, 12)
	_hint.z_index = 20
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	add_child(_hint)
	if needs_interact():
		add_to_group("interactable")


## true si este producto se recoge con E (objetos y compras).
func needs_interact() -> bool:
	return require_interact and (kind == Kind.ITEM or price > 0)


func _physics_process(delta: float) -> void:
	_time += delta
	position.y += sin(_time * 4.0) * 0.15  # pequeño flote para que se note
	if _taken:
		return
	if needs_interact():
		_touching_player = null
		for body in get_overlapping_bodies():
			if body is Player:
				_touching_player = body
		_hint.visible = _touching_player != null
		if _touching_player:
			set_hint(_touching_player.interact_hint(self))
			# La caja va encima del nombre del objeto, para no tapar los avisos de abajo.
			_hint.position.y = item_label.position.y - _hint.size.y - 2.0 if kind == Kind.ITEM else -16.0 - _hint.size.y
		return
	var touching := false
	for body in get_overlapping_bodies():
		if not body.has_method("collect"):
			continue
		touching = true
		if price > 0 and body.get("credits") != null and body.credits < price:
			if not _refused_shown:
				_refused_shown = true
				purchase_refused.emit(price)
			continue
		if body.collect(self):
			_taken = true
			collected.emit()
			queue_free()
			return
	if not touching:
		_refused_shown = false


## Texto de la caja de ayuda (sin BBCode, para pruebas).
var hint_text: String = ""


func set_hint(action: String) -> void:
	var text := action
	if kind == Kind.ITEM and item and item.description != "":
		text += "\n" + item.description
	if text == _hint_source:
		return
	_hint_source = text
	hint_text = text
	var lines := text.split("\n")
	var bb := "[center]" + KeyCaps.bbcode(lines[0])
	if lines.size() > 1:
		bb += "\n[color=#c8c8d4]" + "\n".join(lines.slice(1)) + "[/color]"
	_hint.text = bb + "[/center]"


func describe() -> String:
	match kind:
		Kind.CREDITS:
			return "+%d créditos" % amount
		Kind.COFFEE:
			return "Café de la cafetería (+%d estabilidad)" % amount
		Kind.STABILITY_UP:
			return "Bono de estabilidad (+%d estabilidad máxima)" % amount
	return "%s: %s" % [item.display_name, item.description] if item else "Objeto"


# --- Recoger con E (Fase 7B) -------------------------------------------------------

func can_interact(player: Player) -> bool:
	return not _taken and _touching_player == player


## Se lo llevó el jugador por otra vía (cambio en el morral, Fase 8A).
func finish() -> void:
	if _taken:
		return
	_taken = true
	collected.emit()
	queue_free()


## El jugador pulsó E encima. Devuelve true si se recogió o compró.
func interact(player: Player) -> bool:
	if _taken:
		return false
	if price > 0 and player.credits < price:
		purchase_refused.emit(price)
		return false
	if player.collect(self):
		_taken = true
		collected.emit()
		queue_free()
		return true
	return false
