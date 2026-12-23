package main

Selection_Animation :: struct {
	piece:   ^Chess_Piece,
	frame:   int,
	elapsed: f32,
}

animation: Selection_Animation

update_animation :: proc(animation: ^Selection_Animation, piece: ^Chess_Piece, dt: f32) {
	if piece != animation.piece {
		animation^ = {
			piece = piece,
		}
		return
	}

	if piece == nil {
		return
	}

	seconds_per_pose :: 0.2
	animation.elapsed += dt

	for animation.elapsed >= seconds_per_pose {
		animation.elapsed -= seconds_per_pose
		// the animation used for the chess pieces is 4 frames thus we are using modulo of 4
		//  to determine which is the next frame
		animation.frame = (animation.frame + 1) % 4
	}
}
