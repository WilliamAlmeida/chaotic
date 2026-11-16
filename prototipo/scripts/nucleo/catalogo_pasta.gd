class_name CatalogoPasta
extends RefCounted
## Dados que a Pasta consulta (ADR-0002/0003: a regra pura não acessa a autoload Dados).
## Em jogo vem de Dados.para_pasta(); nos testes é montado à mão.

var poderes: Dictionary[String, PoderDados] = {}
var equipamentos: Dictionary[String, EquipamentoDados] = {}
var locais: Dictionary[String, LocalDados] = {}
var monstros: Dictionary[String, MonstroDados] = {}
## Local usado quando alguém não tem carta de Local (R7).
var central: LocalDados
var ajustes: AjustesMao
