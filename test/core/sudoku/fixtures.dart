/// Well-known grids shared by the core tests.
library;

/// The puzzle from the Wikipedia article on sudoku; solvable with singles.
const wikipediaPuzzle =
    '53..7....'
    '6..195...'
    '.98....6.'
    '8...6...3'
    '4..8.3..1'
    '7...2...6'
    '.6....28.'
    '...419..5'
    '....8..79';

/// The unique solution of [wikipediaPuzzle].
const wikipediaSolution =
    '534678912'
    '672195348'
    '198342567'
    '859761423'
    '426853791'
    '713924856'
    '961537284'
    '287419635'
    '345286179';

/// "AI Escargot" by Arto Inkala, a famously hard puzzle that needs far more
/// than singles, locked candidates and naked pairs.
const escargotPuzzle =
    '1....7.9.'
    '.3..2...8'
    '..96..5..'
    '..53..9..'
    '.1..8...2'
    '6....4...'
    '3......1.'
    '.4......7'
    '..7...3..';
