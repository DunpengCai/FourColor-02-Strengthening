# Research targets

## Baseline

On the vertex set Fin n, represent a finite simple graph by a list of pairs of bounded and distinct endpoints. Listing an edge in either order gives the same adjacency. Repetition is permitted. The raw decoder rejects out-of-range vertices and loops.

Given this encoding and an arbitrary list of natural numbers, decide whether it is a proper four-coloring. The list must have length n, each entry must be strictly less than four, and both endpoints of every listed edge must receive distinct colors. The search enumerates all length-n sequences on the palette and returns the first accepted list, or none exactly when no proper coloring exists. Its recursion is on n. The planar success theorem uses the FourColorStudy theorem at the fixed baseline commit and takes its actual geometric plane embedding as a hypothesis.

## Main strengthening

Determine exactly when an arbitrary valid precoloring of a finite vertex subset extends to the subgraph obtained by adding one fresh vertex, while preserving the colors already assigned. Define the set of distinct colors used by the fresh vertex's already assigned neighbors. Prove that an extension exists exactly when that set has cardinality less than four. Implement a finite palette search that produces a witness under this condition and preserves the original colors. The neighbor-count bound of three is a sufficient condition. It is possible to have more assigned neighbors without exhausting the palette.

Generalize the criterion to a palette of size q. For an admissible order of fresh vertices, each with fewer than q already assigned neighbors at its step, prove that the iterative procedure returns a proper extension agreeing on the original region.

Test the sharp boundary on a star, whose leaves can use all four colors. The extension results apply to simple graphs with decidable adjacency. The global planar search uses the exponential baseline. The two 2026 algorithms are literature baselines.
