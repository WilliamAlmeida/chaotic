class_name SalvamentoCodec
extends RefCounted
## Conversão genérica entre Resources de dados e valores prontos para JSON (salvar-e-carregar.md, regra 3).
##
## Percorre as propriedades de script **com armazenamento** (`@export`, `@export_storage`) de cada objeto; um campo
## novo no EstadoJogo (ou em qualquer Resource aninhado) é salvo sem mexer neste código. No carregamento:
## - campo que falta no arquivo fica com o valor padrão do script;
## - campo que o script não tem mais é ignorado (vira aviso);
## - campo com valor de tipo errado fica com o padrão (vira aviso).
## O tipo de cada valor vem da declaração no script (propriedade, Array tipado, Dictionary tipado), nunca do
## arquivo. Onde a declaração não diz o tipo (Array/Dictionary sem tipo), o valor leva uma etiqueta
## `{"$tipo": ..., "v": ...}`. Objeto é sempre Resource de uma classe do projeto (ou nativa) instanciada por nome;
## o arquivo nunca carrega script nem executa código. Referências repetidas ao mesmo objeto viram `{"$ref": id}`,
## e a identidade volta igual no carregamento.

const CHAVE_ID := "$id"
const CHAVE_REF := "$ref"
const CHAVE_TIPO := "$tipo"
const CHAVE_CLASSE := "$classe"
const CHAVE_ELEMENTO := "$elemento"
const CHAVE_VALOR := "v"
## Maior inteiro que o JSON (double) guarda sem perda; acima disso o inteiro vai como texto.
const INT_SEGURO := 9007199254740992

## Tipos com componentes numéricos gravados como lista: {tipo: quantidade de componentes}.
const COMPONENTES := {
	TYPE_VECTOR2: 2, TYPE_VECTOR2I: 2, TYPE_VECTOR3: 3, TYPE_VECTOR3I: 3, TYPE_VECTOR4: 4, TYPE_VECTOR4I: 4,
	TYPE_COLOR: 4, TYPE_QUATERNION: 4,
}
## Tipos com componentes inteiros.
const COMPONENTES_INT := [TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I]
## Arrays compactos gravados como lista simples.
const COMPACTOS := [
	TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY,
	TYPE_PACKED_STRING_ARRAY,
]
## Tipos que nunca entram num save (ADR-0002: o EstadoJogo só guarda dados).
const PROIBIDOS := [TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]

## Avisos da última operação (campo ignorado, tipo errado, valor não suportado). Não impedem o carregamento.
var avisos: Array[String] = []

var _ids: Dictionary = {}
var _proximo_id := 1
var _objetos: Dictionary = {}
var _brutos: Dictionary = {}

static var _scripts_por_classe: Dictionary = {}


## Propriedades de script com armazenamento (as que vão para o save), na ordem do script.
static func propriedades_salvas(obj: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for p: Dictionary in obj.get_property_list():
		var uso: int = p["usage"]
		if uso & PROPERTY_USAGE_SCRIPT_VARIABLE and uso & PROPERTY_USAGE_STORAGE:
			lista.append(p)
	return lista


## Script da classe global `nome` (class_name do projeto), ou null. Só scripts dentro de res://.
static func script_da_classe(nome: StringName) -> Script:
	if nome == &"":
		return null
	if _scripts_por_classe.is_empty():
		for c: Dictionary in ProjectSettings.get_global_class_list():
			var caminho: String = c["path"]
			if caminho.begins_with("res://"):
				_scripts_por_classe[StringName(c["class"])] = caminho
	if not _scripts_por_classe.has(nome):
		return null
	return load(_scripts_por_classe[nome]) as Script


## Converte o objeto num Dictionary pronto para JSON.stringify.
func codificar(obj: Object) -> Dictionary:
	avisos.clear()
	_ids.clear()
	_proximo_id = 1
	var r: Variant = _codificar_objeto(obj, "")
	return r if r is Dictionary else {}


## Preenche `obj` (já criado, com os valores padrão) com os dados lidos de um arquivo.
func preencher(obj: Object, dados: Dictionary) -> void:
	avisos.clear()
	_objetos.clear()
	_brutos.clear()
	_indexar(dados)
	var id: Variant = _para_int(dados.get(CHAVE_ID))
	if id != null:
		_objetos[id] = obj
	_preencher(obj, dados, "")


# ---------------------------------------------------------------------
# Codificar
# ---------------------------------------------------------------------

func _codificar_objeto(obj: Object, caminho: String) -> Variant:
	if obj == null:
		return null
	if not obj is Resource:
		_avisar("%s: só Resources de dados entram no save (%s ignorado)" % [caminho, obj.get_class()])
		return null
	var iid := obj.get_instance_id()
	if _ids.has(iid):
		return {CHAVE_REF: _ids[iid]}
	var id := _proximo_id
	_proximo_id += 1
	_ids[iid] = id
	var d := {CHAVE_ID: id}
	for p: Dictionary in propriedades_salvas(obj):
		var nome: String = p["name"]
		var r := _codificar(obj.get(nome), _desc_propriedade(p, null), _juntar(caminho, nome))
		if r[0]:
			d[nome] = r[1]
	return d


## [ok, valor JSON]
func _codificar(v: Variant, desc: Dictionary, caminho: String) -> Array:
	var tipo: int = desc["tipo"]
	if tipo == TYPE_NIL:
		return _codificar_livre(v, caminho)
	if tipo == TYPE_OBJECT:
		if v != null and not v is Object:
			return _falha(caminho, "esperava objeto")
		return [true, _codificar_objeto(v, caminho)]
	if typeof(v) != tipo:
		return _falha(caminho, "tipo %s diferente do declarado (%s)" % [type_string(typeof(v)), type_string(tipo)])
	match tipo:
		TYPE_BOOL, TYPE_STRING:
			return [true, v]
		TYPE_INT:
			return [true, str(v) if absi(v) > INT_SEGURO else v]
		TYPE_FLOAT:
			return [true, _codificar_float(v)]
		TYPE_STRING_NAME, TYPE_NODE_PATH:
			return [true, String(v)]
		TYPE_ARRAY:
			return [true, _codificar_array(v, caminho)]
		TYPE_DICTIONARY:
			return [true, _codificar_dicionario(v, caminho)]
	if COMPONENTES.has(tipo):
		var lista: Array = []
		for i in int(COMPONENTES[tipo]):
			lista.append(_codificar_float(float(v[i])) if typeof(v[i]) == TYPE_FLOAT else v[i])
		return [true, lista]
	if COMPACTOS.has(tipo):
		var lista: Array = []
		for x: Variant in v:
			lista.append(_codificar_float(x) if typeof(x) == TYPE_FLOAT else x)
		return [true, lista]
	if tipo == TYPE_PACKED_BYTE_ARRAY:
		return [true, Marshalls.raw_to_base64(v)]
	return _falha(caminho, "tipo %s não suportado no save" % type_string(tipo))


func _codificar_float(f: float) -> Variant:
	if is_nan(f):
		return "nan"
	if is_inf(f):
		return "inf" if f > 0.0 else "-inf"
	return f


func _codificar_array(a: Array, caminho: String) -> Array:
	var desc := _desc_elemento_array(a)
	var lista: Array = []
	for i in a.size():
		var r := _codificar(a[i], desc, "%s[%d]" % [caminho, i])
		if r[0]:
			lista.append(r[1])
	return lista


## Dictionary vira lista de pares [chave, valor] (a chave do JSON só pode ser texto).
func _codificar_dicionario(d: Dictionary, caminho: String) -> Array:
	var dk := _desc_chave(d)
	var dv := _desc_valor(d)
	var pares: Array = []
	for k: Variant in d:
		var rk := _codificar(k, dk, "%s{chave}" % caminho)
		var rv := _codificar(d[k], dv, "%s[%s]" % [caminho, str(k)])
		if rk[0] and rv[0]:
			pares.append([rk[1], rv[1]])
	return pares


## Valor sem tipo declarado: texto, booleano e null vão puros; o resto leva a etiqueta do tipo.
func _codificar_livre(v: Variant, caminho: String) -> Array:
	var t := typeof(v)
	match t:
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return [true, v]
		TYPE_OBJECT:
			var classe := _nome_classe(v)
			if classe == &"" or not v is Resource:
				return _falha(caminho, "objeto sem class_name ou que não é Resource")
			return [true, {CHAVE_TIPO: "Object", CHAVE_CLASSE: String(classe), CHAVE_VALOR: _codificar_objeto(v, caminho)}]
	if PROIBIDOS.has(t):
		return _falha(caminho, "tipo %s não entra no save" % type_string(t))
	var r := _codificar(v, _desc(t), caminho)
	if not r[0]:
		return r
	var etiqueta := {CHAVE_TIPO: type_string(t), CHAVE_VALOR: r[1]}
	if t == TYPE_ARRAY and (v as Array).is_typed():
		var a: Array = v
		etiqueta[CHAVE_ELEMENTO] = type_string(a.get_typed_builtin())
		if a.get_typed_builtin() == TYPE_OBJECT:
			var s: Script = a.get_typed_script()
			etiqueta[CHAVE_CLASSE] = String(s.get_global_name() if s != null else a.get_typed_class_name())
	return [true, etiqueta]


# ---------------------------------------------------------------------
# Decodificar
# ---------------------------------------------------------------------

## Junta todos os objetos com $id do arquivo, para resolver $ref em qualquer ordem.
func _indexar(j: Variant) -> void:
	if j is Dictionary:
		var id: Variant = _para_int((j as Dictionary).get(CHAVE_ID))
		if id != null and not _brutos.has(id):
			_brutos[id] = j
		for k: Variant in j:
			_indexar(j[k])
	elif j is Array:
		for x: Variant in j:
			_indexar(x)


func _preencher(obj: Object, dados: Dictionary, caminho: String) -> void:
	var conhecidos := {}
	for p: Dictionary in propriedades_salvas(obj):
		var nome: String = p["name"]
		conhecidos[nome] = true
		if not dados.has(nome):
			continue
		var alvo := _juntar(caminho, nome)
		var r := _decodificar(dados[nome], _desc_propriedade(p, obj.get(nome)), alvo)
		if r[0]:
			obj.set(nome, r[1])
		else:
			_avisar("%s: valor inválido no arquivo; ficou o padrão" % alvo)
	for k: Variant in dados:
		if k is String and not (k as String).begins_with("$") and not conhecidos.has(k):
			_avisar("%s: campo desconhecido ignorado" % _juntar(caminho, k))


## [ok, valor]
func _decodificar(j: Variant, desc: Dictionary, caminho: String) -> Array:
	var tipo: int = desc["tipo"]
	match tipo:
		TYPE_NIL:
			return _decodificar_livre(j, caminho)
		TYPE_OBJECT:
			return _decodificar_objeto(j, desc, caminho)
		TYPE_BOOL:
			return [true, j] if j is bool else _falha(caminho, "esperava booleano")
		TYPE_INT:
			var i: Variant = _para_int(j)
			return [true, i] if i != null else _falha(caminho, "esperava inteiro")
		TYPE_FLOAT:
			var f: Variant = _para_float(j)
			return [true, f] if f != null else _falha(caminho, "esperava número")
		TYPE_STRING:
			return [true, j] if j is String else _falha(caminho, "esperava texto")
		TYPE_STRING_NAME:
			return [true, StringName(j)] if j is String else _falha(caminho, "esperava texto")
		TYPE_NODE_PATH:
			return [true, NodePath(j)] if j is String else _falha(caminho, "esperava texto")
		TYPE_ARRAY:
			return _decodificar_array(j, desc.get("proto"), caminho)
		TYPE_DICTIONARY:
			return _decodificar_dicionario(j, desc.get("proto"), caminho)
		TYPE_PACKED_BYTE_ARRAY:
			return [true, Marshalls.base64_to_raw(j)] if j is String else _falha(caminho, "esperava base64")
	if COMPONENTES.has(tipo):
		return _decodificar_componentes(j, tipo, caminho)
	if COMPACTOS.has(tipo):
		return _decodificar_compacto(j, tipo, caminho)
	return _falha(caminho, "tipo %s não suportado no save" % type_string(tipo))


func _decodificar_objeto(j: Variant, desc: Dictionary, caminho: String) -> Array:
	if j == null:
		return [true, null]
	if not j is Dictionary:
		return _falha(caminho, "esperava objeto")
	var d: Dictionary = j
	if d.has(CHAVE_REF):
		var ref: Variant = _para_int(d[CHAVE_REF])
		if ref == null:
			return _falha(caminho, "$ref inválido")
		if not _objetos.has(ref):
			if not _brutos.has(ref):
				return _falha(caminho, "$ref %s sem objeto" % str(ref))
			return _construir(_brutos[ref], desc, caminho)
		var existente: Object = _objetos[ref]
		if not _do_tipo(existente, desc):
			return _falha(caminho, "$ref %s aponta para outro tipo" % str(ref))
		return [true, existente]
	var id: Variant = _para_int(d.get(CHAVE_ID))
	if id != null and _objetos.has(id):
		var ja: Object = _objetos[id]
		return [true, ja] if _do_tipo(ja, desc) else _falha(caminho, "objeto repetido com outro tipo")
	return _construir(d, desc, caminho)


func _construir(d: Dictionary, desc: Dictionary, caminho: String) -> Array:
	var obj := _instanciar(desc)
	if obj == null:
		return _falha(caminho, "classe %s não pode ser criada" % str(desc.get("classe", "")))
	var id: Variant = _para_int(d.get(CHAVE_ID))
	if id != null:
		_objetos[id] = obj
	_preencher(obj, d, caminho)
	return [true, obj]


func _decodificar_array(j: Variant, proto: Variant, caminho: String) -> Array:
	if not j is Array:
		return _falha(caminho, "esperava lista")
	var novo: Array = (proto as Array).duplicate() if proto is Array else []
	novo.clear()
	var desc := _desc_elemento_array(novo)
	var lista: Array = j
	for i in lista.size():
		var r := _decodificar(lista[i], desc, "%s[%d]" % [caminho, i])
		if r[0]:
			novo.append(r[1])
		else:
			_avisar("%s[%d]: item inválido ignorado" % [caminho, i])
	return [true, novo]


func _decodificar_dicionario(j: Variant, proto: Variant, caminho: String) -> Array:
	if not j is Array:
		return _falha(caminho, "esperava lista de pares")
	var novo: Dictionary = (proto as Dictionary).duplicate() if proto is Dictionary else {}
	novo.clear()
	var dk := _desc_chave(novo)
	var dv := _desc_valor(novo)
	for par: Variant in j:
		if not par is Array or (par as Array).size() != 2:
			_avisar("%s: par inválido ignorado" % caminho)
			continue
		var rk := _decodificar(par[0], dk, "%s{chave}" % caminho)
		if not rk[0]:
			_avisar("%s: chave inválida ignorada" % caminho)
			continue
		var rv := _decodificar(par[1], dv, "%s[%s]" % [caminho, str(rk[1])])
		if not rv[0]:
			_avisar("%s[%s]: valor inválido ignorado" % [caminho, str(rk[1])])
			continue
		novo[rk[1]] = rv[1]
	return [true, novo]


func _decodificar_componentes(j: Variant, tipo: int, caminho: String) -> Array:
	var n: int = COMPONENTES[tipo]
	if not j is Array or (j as Array).size() != n:
		return _falha(caminho, "esperava %d números" % n)
	var c: Array = []
	for x: Variant in j:
		var f: Variant = _para_int(x) if COMPONENTES_INT.has(tipo) else _para_float(x)
		if f == null:
			return _falha(caminho, "componente inválido")
		c.append(f)
	match tipo:
		TYPE_VECTOR2: return [true, Vector2(c[0], c[1])]
		TYPE_VECTOR2I: return [true, Vector2i(c[0], c[1])]
		TYPE_VECTOR3: return [true, Vector3(c[0], c[1], c[2])]
		TYPE_VECTOR3I: return [true, Vector3i(c[0], c[1], c[2])]
		TYPE_VECTOR4: return [true, Vector4(c[0], c[1], c[2], c[3])]
		TYPE_VECTOR4I: return [true, Vector4i(c[0], c[1], c[2], c[3])]
		TYPE_COLOR: return [true, Color(c[0], c[1], c[2], c[3])]
		TYPE_QUATERNION: return [true, Quaternion(c[0], c[1], c[2], c[3])]
	return _falha(caminho, "tipo não suportado")


func _decodificar_compacto(j: Variant, tipo: int, caminho: String) -> Array:
	if not j is Array:
		return _falha(caminho, "esperava lista")
	var itens: Array = []
	for x: Variant in j:
		var v: Variant
		match tipo:
			TYPE_PACKED_STRING_ARRAY:
				v = x if x is String else null
			TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
				v = _para_int(x)
			_:
				v = _para_float(x)
		if v == null:
			return _falha(caminho, "item inválido")
		itens.append(v)
	match tipo:
		TYPE_PACKED_STRING_ARRAY: return [true, PackedStringArray(itens)]
		TYPE_PACKED_INT32_ARRAY: return [true, PackedInt32Array(itens)]
		TYPE_PACKED_INT64_ARRAY: return [true, PackedInt64Array(itens)]
		TYPE_PACKED_FLOAT32_ARRAY: return [true, PackedFloat32Array(itens)]
	return [true, PackedFloat64Array(itens)]


func _decodificar_livre(j: Variant, caminho: String) -> Array:
	if j == null or j is bool or j is String:
		return [true, j]
	if j is float or j is int:
		return [true, j]
	if not j is Dictionary or not (j as Dictionary).has(CHAVE_TIPO):
		return _falha(caminho, "valor sem tipo")
	var d: Dictionary = j
	var nome_tipo := str(d[CHAVE_TIPO])
	if nome_tipo == "Object":
		# A classe vem do arquivo: só vale classe do projeto (class_name em res://), nunca nativa.
		var classe := StringName(str(d.get(CHAVE_CLASSE, "")))
		var desc_objeto := _desc(TYPE_OBJECT, classe)
		desc_objeto["so_projeto"] = true
		return _decodificar_objeto(d.get(CHAVE_VALOR), desc_objeto, caminho)
	var tipo := _tipo_por_nome(nome_tipo)
	if tipo < 0:
		return _falha(caminho, "tipo '%s' desconhecido" % nome_tipo)
	var desc := _desc(tipo)
	if tipo == TYPE_ARRAY and d.has(CHAVE_ELEMENTO):
		var proto: Variant = _array_tipado(str(d[CHAVE_ELEMENTO]), StringName(str(d.get(CHAVE_CLASSE, ""))))
		if proto == null:
			return _falha(caminho, "tipo de elemento desconhecido")
		desc["proto"] = proto
	return _decodificar(d.get(CHAVE_VALOR), desc, caminho)


# ---------------------------------------------------------------------
# Tipos
# ---------------------------------------------------------------------

## Descritor de tipo: {tipo, classe, script, proto}. tipo TYPE_NIL = Variant (sem tipo declarado).
func _desc(tipo: int, classe: StringName = &"", script: Script = null, proto: Variant = null) -> Dictionary:
	if tipo == TYPE_OBJECT and script == null:
		script = script_da_classe(classe)
	return {"tipo": tipo, "classe": classe, "script": script, "proto": proto}


func _desc_propriedade(p: Dictionary, atual: Variant) -> Dictionary:
	var tipo: int = p["type"]
	if tipo == TYPE_OBJECT:
		var classe := StringName(p["class_name"])
		if classe == &"":
			classe = StringName(p["hint_string"])
		return _desc(TYPE_OBJECT, classe)
	return _desc(tipo, &"", null, atual)


func _desc_elemento_array(a: Array) -> Dictionary:
	return _desc(a.get_typed_builtin(), a.get_typed_class_name(), a.get_typed_script())


func _desc_chave(d: Dictionary) -> Dictionary:
	return _desc(d.get_typed_key_builtin(), d.get_typed_key_class_name(), d.get_typed_key_script())


func _desc_valor(d: Dictionary) -> Dictionary:
	return _desc(d.get_typed_value_builtin(), d.get_typed_value_class_name(), d.get_typed_value_script())


## Cria o objeto do tipo declarado: classe do projeto (script em res://) ou Resource nativo. Nunca Node.
func _instanciar(desc: Dictionary) -> Object:
	var s: Script = desc["script"]
	if s != null:
		if not ClassDB.is_parent_class(s.get_instance_base_type(), &"Resource") or not s.can_instantiate():
			return null
		return s.new()
	var classe: StringName = desc["classe"]
	if desc.get("so_projeto", false) or classe == &"" or not ClassDB.class_exists(classe):
		return null
	# Resource nativo só quando a declaração no script pede; nunca Script (nem com código vazio).
	if ClassDB.can_instantiate(classe) and ClassDB.is_parent_class(classe, &"Resource") \
			and not ClassDB.is_parent_class(classe, &"Script"):
		return ClassDB.instantiate(classe)
	return null


func _do_tipo(obj: Object, desc: Dictionary) -> bool:
	var s: Script = desc["script"]
	if s != null:
		return is_instance_of(obj, s)
	var classe: StringName = desc["classe"]
	return classe == &"" or obj.is_class(classe)


func _nome_classe(obj: Object) -> StringName:
	var s: Script = obj.get_script()
	if s != null:
		return s.get_global_name()
	return StringName(obj.get_class())


func _tipo_por_nome(nome: String) -> int:
	for t in TYPE_MAX:
		if type_string(t) == nome and t != TYPE_OBJECT and not PROIBIDOS.has(t):
			return t
	return -1


func _array_tipado(nome_tipo: String, classe: StringName) -> Variant:
	var t := _tipo_por_nome(nome_tipo) if nome_tipo != "Object" else TYPE_OBJECT
	if t < 0:
		return null
	if t != TYPE_OBJECT:
		return Array([], t, &"", null)
	var s := script_da_classe(classe)
	if s != null:
		return Array([], TYPE_OBJECT, s.get_instance_base_type(), s)
	return null


func _para_int(j: Variant) -> Variant:
	if j is int:
		return j
	if j is float and is_finite(j) and j == floorf(j) and absf(j) <= 9.2e18:
		return int(j)
	if j is String and (j as String).is_valid_int():
		return (j as String).to_int()
	return null


func _para_float(j: Variant) -> Variant:
	if j is float or j is int:
		return float(j)
	if j is String:
		match j:
			"nan": return NAN
			"inf": return INF
			"-inf": return -INF
	return null


func _falha(caminho: String, motivo: String) -> Array:
	_avisar("%s: %s" % [caminho, motivo])
	return [false, null]


func _avisar(texto: String) -> void:
	avisos.append(texto)


func _juntar(caminho: String, nome: String) -> String:
	return nome if caminho == "" else "%s.%s" % [caminho, nome]
