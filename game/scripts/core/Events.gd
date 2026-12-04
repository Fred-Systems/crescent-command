extends Node

signal building_added(building)
signal building_destroyed(building)
signal projectile_launched(projectile)
signal projectile_intercepted(projectile)
signal explosion(q, r, radius, color)
signal resources_changed(player_index)
signal network_changed(player_index)
signal fog_changed
signal message(text, kind)
signal game_over(result)
signal selection_changed(building)
signal tutorial_step(text)
signal stats_changed
