let seed_def = new_definition `Seed p = graphl (maxGon p)`;;
let planeGraphsP_def = new_definition
  `planeGraphsP p =
   { g | (Seed p,g) IN RTranCl (next_plane p)  /\ finalGraph g} `;;
let planeGraphs_def = new_definition
  `PlaneGraphs = UNIONS (IMAGE planeGraphsP UNIV)`;;
