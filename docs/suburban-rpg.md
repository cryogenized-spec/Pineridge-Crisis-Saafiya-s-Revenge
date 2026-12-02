# Upper Pineridge street and character systems

Press **Tab** to open Saafiya’s sheet and allocate points. Experience from combat, negotiation and successful access carries into the next chapter. Strength increases melee damage, Dexterity affects movement and half-brick throws, and Charisma and Grit help at the dialogue checks. Press **G** to throw a carried half-brick. **E** opens a conversation when a nearby civilian, looter or officer is available. Pick a reply or use **1–4**. An unsuccessful Bluff can raise suspicion, and an unsuccessful Intimidate can make a hostile character attack.

## Properties and vehicles

The roadside toolbox near the Mustang contains a crowbar, grinder and 20V battery pack. **E** checks a gate, door or trunk. **Shift+E** prefers the grinder when both tools are available. Stay nearby until the lock opens. A crowbar fits in the Offhand slot for melee and opens ordinary locks. The larger grinder uses a battery charge and alerts nearby characters and dogs. **Shift+E** near the Mustang boot recharges the pack. Shooting a vehicle can damage its panels or glass, while locks use the interaction system. Call through the Jacobs gate with **E** to open it for the house mission.

The street has fenced yards, parking bays, and roofed carports that fade as Saafiya walks underneath. Traffic brakes for live pedestrians at cruise speed. Rushing cars can clip them, carry them briefly across the roof, and leave them knocked down behind the vehicle. Patrols ignore incidental street activity and respond to direct provocation. K9 pickups can deploy a pursuit dog. Yard dogs bark and track movement from inside their fences.

The dog recordings used in Upper Pineridge are German Shepherd Barking by audiopapkin (302356), Free Dog Bark Sound by Dragon Studio (427412) for the Fox Terrier, Barking of a Small Dog by spinopel (393124) for the Jack Russell, and the supplied Pitbull Barking #3 for the Pitbull.

## Driver behaviour and recurring vehicles

Upper Pineridge traffic uses four ordinary driver profiles. Timid drivers hurry away. Cautious drivers tap the brakes and leave slowly. Panicked drivers brake and then accelerate harder. Confrontational drivers pause longer and may get out if Saafiya blocks their way. Patrols use their own reactions.

A direct hit to a civilian vehicle can promote it to the scripted hostile encounter type. The default roll is 10%, checked once per vehicle, with at most one scheduled return per visit. A still-operable marked vehicle may go offscreen and return after 75 seconds from the other side. The game reuses its paint, driver identity and damage, and the returning driver can stop by the incident and confront Saafiya if she is nearby. The visit can end quietly. Civilian return encounters are local to the scene and use the existing driver gestures. There is currently no campaign faction-state binding for these events.

The driving profile order, reaction speeds, brake durations, return chance and delay, confrontation duration, and coast deceleration are in `balance/ridge_traffic.tres`. Bodywork, individual panes, lights, wheel damage and operability use independent arcade states. Loss of control uses the last measured movement, deceleration and a small turn driven by wheel damage. The wreck sweeps against parked cars, buildings, closed gates, road edges and other traffic and can trigger the existing character knockdown. A vehicle disabled while stopped stays in place.

## Dogs and garden art

Dogs choose breed-specific, seeded goals. Yard dogs can wander, sniff, rest or respond to movement by the fence. Working dogs approach with changing offsets and can briefly pause. Sudden noise can startle either type. Visual facing follows the dog's smoothed movement heading with a margin around each direction boundary. The eight breed atlases contain independently rendered views with four gait frames and one still per direction. The animation clock advances with actual travel, so obstacle corrections do not restart it.

The transparent `ridge_vegetation.png` atlas contains twelve painted plant variants, including two trees, hibiscus, bougainvillea, aloe, cycad, croton, strelitzia, ornamental grass, hedge and two verge plants. Their placement keeps gate approaches clear and uses separate ground shadows. The foliage is decorative and static. The existing structural obstacles remain authoritative. `tools/bake_ridge_dogs.py` records the dog asset pipeline and `tools/pack_ridge_vegetation.py` crops the source plant sheet.

## Police response to an officer down

Upper Pineridge gives each qualifying officer takedown a 25% chance to dispatch one additional marked police vehicle. A successful roll uses the street's single callout for that visit. The responding officer cannot trigger another callout.

By default the vehicle enters after a five-second dispatch delay, drives to the road beside the incident, and checks the area for ten seconds before continuing. The crew can show suspicion about visible activity near the scene. Seeing Saafiya fire, or being struck while the crew can see her, can prompt one officer to step out. Once the officer loses sight, the search lasts up to four seconds and uses her last seen position. The ordinary patrols and existing K9 reaction still handle direct provocation separately.

The settings are in `balance/ridge_police.tres`. The resource controls the dispatch probability, delay, inspection time, sight distance, and time before an officer loses contact.

## Silver sedan and Jacobs pantry

Three looters gather around the silver sedan. Watch for the slowly repositioning sprayer when moving around the car. A hit briefly limits movement and aiming and adds an orange blur. The CZ drop and the Bowie accessory use the supplied art with a transparent green-screen material. The Bowie keeps the existing knife attack animation.

Use **E** on the pantry door to take hold of it. Walk right to pull it shut and turn the key once the door has closed. Press **E** again to release the panel or reopen it from outside. The upstairs noise response and chair encounter still use the Jacobs house rules.
