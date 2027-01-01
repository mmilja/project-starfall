extends "measured_cycle01_group_policy_probe.gd"
## Separate opt-in observation: retain 300 ms steering/decision latency, but
## abstain from firing for 3 simulated seconds to witness early authored group
## cues/bolts that a quick primary can otherwise defeat before they commit.
## Never blend these flights into the ordinary group-policy denominator.
func flight(scene:Sortie,policy:String,observation_hold_ticks:=0,reaction_ticks:=0,observer:Callable=Callable(),ceiling_ticks:=MAX_FLIGHT_TICKS)->Dictionary:
	return super.flight(scene,policy,maxi(180,observation_hold_ticks),reaction_ticks,observer,ceiling_ticks)
