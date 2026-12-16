extends RefCounted

## Finite source-local arcade firing clocks. Extra cadence is not a
## global timer multiplier and never extends past the last base volley.
const BASE_INTERVAL:=2.4
const WARNING:=.6

static func clocks(first:float,travel:float,multiplier:int)->Array[float]:
	var result:Array[float]=[]
	if multiplier not in [1,2,3] or not is_finite(first) or not is_finite(travel) or first<WARNING or travel<=first or travel>120.0:return result
	var gaps:=floori((travel-first-.000001)/BASE_INTERVAL)
	if gaps<1:return result
	for i in range(gaps*multiplier+1):result.append(first+float(i)*BASE_INTERVAL/multiplier)
	return result
