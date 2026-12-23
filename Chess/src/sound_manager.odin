package main

import rl "vendor:raylib"

move_capture_sound: rl.Sound
move_self_sound: rl.Sound
move_check_sound: rl.Sound
game_end_sound: rl.Sound
castles_sound: rl.Sound
promote_sound: rl.Sound

init_sounds :: proc() {
	rl.InitAudioDevice()
	move_capture_sound = rl.LoadSound("assets/sfx/capture.mp3")
	move_self_sound = rl.LoadSound("assets/sfx/move-self.mp3")
	move_check_sound = rl.LoadSound("assets/sfx/move-check.mp3")
	game_end_sound = rl.LoadSound("assets/sfx/game-end.webm")
	castles_sound = rl.LoadSound("assets/sfx/castle.mp3")
	promote_sound = rl.LoadSound("assets/sfx/promote.mp3")
}

clear_sounds :: proc() {
	rl.UnloadSound(move_capture_sound)
	rl.UnloadSound(move_self_sound)
	rl.UnloadSound(move_check_sound)
	rl.UnloadSound(game_end_sound)
	rl.UnloadSound(castles_sound)
	rl.UnloadSound(promote_sound)
	rl.CloseAudioDevice()
}
