"""Capital letters three voxels wide and five tall, for words too small to shrink from a picture."""

import numpy as np

HEIGHT = 5
SPACE = 2
# Each letter's rows from top to bottom; a # is a voxel.
LETTERS = {
    "A": ".#. #.# ### #.# #.#",
    "B": "##. #.# ##. #.# ##.",
    "C": ".## #.. #.. #.. .##",
    "D": "##. #.# #.# #.# ##.",
    "E": "### #.. ##. #.. ###",
    "F": "### #.. ##. #.. #..",
    "G": ".## #.. #.# #.# .##",
    "H": "#.# #.# ### #.# #.#",
    "I": "# # # # #",
    "J": "..# ..# ..# #.# .#.",
    "K": "#.# #.# ##. #.# #.#",
    "L": "#.. #.. #.. #.. ###",
    "M": "#...# ##.## #.#.# #...# #...#",
    "N": "#..# ##.# #.## #..# #..#",
    "O": "### #.# #.# #.# ###",
    "P": "##. #.# ##. #.. #..",
    "Q": "### #.# #.# ### ..#",
    "R": "##. #.# ##. #.# #.#",
    "S": ".## #.. .#. ..# ##.",
    "T": "### .#. .#. .#. .#.",
    "U": "#.# #.# #.# #.# ###",
    "V": "#.# #.# #.# #.# .#.",
    "W": "#...# #...# #.#.# ##.## #...#",
    "X": "#.# #.# .#. #.# #.#",
    "Y": "#.# #.# .#. .#. .#.",
    "Z": "### ..# .#. #.. ###",
    "2": "##. ..# .#. #.. ###",
    "4": "#.# #.# ### ..# ..#",
    "'": "# # . . .",
    "•": ".. ## ## .. ..",
}


def write(words: str) -> np.ndarray:
    """The words as rows of voxels: true where there is one."""
    columns = [np.zeros((HEIGHT, 0), bool)]
    for letter in words:
        if letter == " ":
            columns.append(np.zeros((HEIGHT, SPACE), bool))
            continue
        rows = LETTERS[letter].split()
        columns.append(np.array([[mark == "#" for mark in row] for row in rows]))
        columns.append(np.zeros((HEIGHT, 1), bool))
    return np.hstack(columns[:-1])
