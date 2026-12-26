extends RefCounted

## Finite source-local arcade firing clocks. Extra cadence is not a
## global timer multiplier and never extends past the last base volley.
const BASE_INTERVAL:=2.4
const WARNING:=.6

static func clocks(first:float,travel:float,multiplier:int,interval_scale:=1.0)->Array[float]:
	var result:Array[float]=[]
	if multiplier not in [1,2,3] or not is_finite(first) or not is_finite(travel) or first<WARNING or travel<=first or travel>120.0:return result
	var gaps:=floori((travel-first-.000001)/BASE_INTERVAL)
	if gaps<1:return result
	for i in range(gaps*multiplier+1):result.append(first+float(i)*BASE_INTERVAL*interval_scale/multiplier)
	return result

## Source clocks for the faster real train, preserving the initial warning.
## Include only physical visible fire within the stock finite route.
static func visible_clocks(first:float,route:FlightRoute,multiplier:int,rate:int,reveal_shift:=0.0,interval_scale:=1.0)->Array[float]:
	var result:Array[float]=[]
	if multiplier not in [1,2,3] or rate not in [1,2] or first<WARNING or route==null or route.travel_seconds+reveal_shift<=first:return result
	if rate==1 and multiplier>1:return clocks(first,route.travel_seconds+reveal_shift,multiplier,interval_scale)
	if rate==1 and interval_scale<1.0:
		for stock_fire in visible_clocks(first,route,multiplier,1,reveal_shift,1.0):
			var shifted:=first+(stock_fire-first)*interval_scale
			if route.position_at(shifted-reveal_shift).y>=0.0:result.append(shifted)
		return result
	var fire:=first;var spacing:=BASE_INTERVAL*interval_scale/float(multiplier*rate)
	var last:=route.travel_seconds+reveal_shift-.000002
	if rate==2:
		var stock:=visible_clocks(first,route,multiplier,1,reveal_shift,interval_scale)
		if stock.is_empty():return result
		# Retain the last regular physical clock, not a later tail. A
		# genuine one-shot station may admit one additional visible beat.
		last=stock.back() if stock.size()>1 else minf(last,first+spacing)
	while fire<=last+.000001 and fire<route.travel_seconds+reveal_shift-.000001:
		if route.position_at(fire-reveal_shift).y>=0.0:result.append(fire)
		fire+=spacing
	return result
