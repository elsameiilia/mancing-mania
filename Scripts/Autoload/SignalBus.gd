extends Node
## SignalBus — semua sinyal game lewat sini (lihat game_guide.md §8.3).

signal coins_updated(coins: int)
signal bag_updated
signal equipped_slots_updated
signal fish_caught(item_id: String, quantity: int)
signal bait_consumed(item_id: String, quantity: int)
signal prompt_changed(text: String)
signal notify(msg: String)
signal map_unlocked(map_id: String)
signal minigame_start(item_id: String)
signal minigame_finished(won: bool)
signal shop_open_requested
