# Road sign training

The Firestore RoadSign document and assets/DB/road_signs/road_signs.json use the same sign IDs. ID 8 is absent in the source. Always sort by numeric ID and display progress by position in the list.

Each sign maps displayed A/B/C letters to stable, original option IDs in optionIds. All four locales share that mapping. Persist only the original IDs and translate them back into display letters on read. A legacy document without optionIds uses identity mapping. Older app releases lack this translation and can misinterpret previously stored letters after a reorder.

The bundled PNG files are renderings of U.S. MUTCD signs from [Wikimedia Commons](https://commons.wikimedia.org/wiki/Category:Manual_on_Uniform_Traffic_Control_Devices). The exact source URLs are listed in [the asset index](../assets/road_signs/index.json). File names in that index describe resource paths only. New URLs outside the index use the network. An optional upperImageUrl shows the companion sign above a plaque or advisory.

Reference material for the STOP and YIELD assemblies, turns on red and warning arrows is in [FHWA MUTCD, Part 2](https://mutcd.fhwa.dot.gov/pdfs/11th_Edition/mutcd11thedition.pdf). The local data tests verify that the original correct option stays correct in each language, check the letter distribution and decode every bundled image.
