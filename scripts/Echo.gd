extends RefCounted

# Narrative experiment 01. The game rules do not depend on these strings.
static func approach(first: bool, has_memory: bool) -> Array:
	if first:
		return ["Vane", "U Vrány, třetí prkno u krbu. Tam ty prachy nikdo nenajde."]
	if has_memory:
		return ["Ozvěna v čepeli", "Třetí prkno u krbu…"]
	return ["Mira", "Vane? Jestli se zas schováváš, tak jdu domů."]


static func possession(first: bool, has_memory: bool) -> Array:
	if first:
		return ["Vane", "Za tenhle meč mi dají aspoň pět zlatek."]
	if has_memory:
		return ["Mira", "Jakej krb? Vždyť je tu zima jak v hrobě."]
	return ["Mira", "Ještě před chvílí jsem ho slyšela."]
