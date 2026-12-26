"""Key poses for the forms no free clip covers. Times are milliseconds and match data/styles."""
from rig import Pose, at, pose_at, write_action


def tingyu_3(rig, idle):
    """斜风入帘: coil over the back leg, then a long dash thrust with the free hand thrown behind."""
    ready = pose_at(rig, idle, 0)

    coil = Pose(rig, ready)
    coil.hips(at(0.02, -0.16, 0.76), yaw=-38, lean=10)
    coil.turn("DEF-spine.001", yaw=-12, lean=6)
    coil.turn("DEF-spine.003", yaw=-14, lean=4)
    coil.turn("DEF-head", yaw=58, lean=-14)
    coil.leg(".L", at(-0.10, 0.34, 0.11), toe_yaw=0, heel=0)
    coil.leg(".R", at(0.14, -0.34, 0.11), toe_yaw=-55, knee=at(0.6, 1, 0))
    coil.aim("DEF-upper_arm.R", at(0.45, -0.85, -0.45))
    coil.aim("DEF-forearm.R", at(0.10, 0.95, 0.10))
    coil.aim("DEF-hand.R", at(0.0, 1.0, 0.0))
    coil.aim_weapon(at(-0.06, 1.0, 0.03))
    coil.aim("DEF-upper_arm.L", at(-0.30, 0.92, 0.05))
    coil.aim("DEF-forearm.L", at(0.25, 0.95, 0.15))
    coil = coil.done()

    def lunge(depth, twist, lean):
        pose = Pose(rig, ready)
        pose.hips(at(0.0, 0.10 + depth, 0.66 - depth * 0.3), yaw=twist, lean=lean)
        pose.turn("DEF-spine.001", yaw=8, lean=8)
        pose.turn("DEF-spine.003", yaw=10, lean=6)
        pose.turn("DEF-head", yaw=-twist - 14, lean=-lean - 12)
        pose.leg(".R", at(0.10, 0.58 + depth, 0.11), toe_yaw=0)
        pose.leg(".L", at(-0.14, -0.62 + depth, 0.16), toe_yaw=28, heel=32)
        pose.turn("DEF-shoulder.R", yaw=16)
        pose.aim("DEF-upper_arm.R", at(0.10, 1.0, 0.02))
        pose.aim("DEF-forearm.R", at(0.02, 1.0, 0.05))
        pose.aim("DEF-hand.R", at(0.0, 1.0, 0.03))
        pose.aim_weapon(at(0.0, 1.0, 0.03))
        pose.aim("DEF-upper_arm.L", at(-0.45, -0.85, 0.12))
        pose.aim("DEF-forearm.L", at(-0.25, -0.95, 0.25))
        return pose.done()

    thrust = lunge(0.0, 26, 16)
    settle = lunge(0.05, 30, 20)
    return write_action(rig, "sword_dash_thrust", [
        (0, ready, "EASE"), (70, coil, "SNAP"), (130, thrust, "EASE"), (190, settle, "EASE"),
        (250, settle, "EASE"), (520, ready, "EASE"),
    ])
