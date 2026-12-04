#!/usr/bin/env python3
"""Authoring helper: builds a two-characters-per-tile stage map from simple
drawing commands and prints it as GDScript rows. Maps in src/stages/*.gd are
the source of truth; this just saves typing while blocking a level out."""
import sys


class Map:
    def __init__(self, w, h, fill="  "):
        self.w, self.h = w, h
        self.g = [[fill for _ in range(w)] for _ in range(h)]

    def set(self, x, y, t, m=None):
        if 0 <= x < self.w and 0 <= y < self.h:
            cur = self.g[y][x]
            self.g[y][x] = (t if t is not None else cur[0]) + (m if m is not None else cur[1])

    def rect(self, x0, y0, x1, y1, t):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, t)

    def frame(self, x0, y0, x1, y1, t):
        for x in range(x0, x1 + 1):
            self.set(x, y0, t)
            self.set(x, y1, t)
        for y in range(y0, y1 + 1):
            self.set(x0, y, t)
            self.set(x1, y, t)

    def room(self, x0, y0, x1, y1, wall, floor):
        self.rect(x0, y0, x1, y1, floor)
        self.frame(x0, y0, x1, y1, wall)

    def mark(self, x, y, m):
        self.set(x, y, None, m)

    def cells(self, pts, t):
        for (x, y) in pts:
            self.set(x, y, t)

    def rows(self):
        return ["".join(r) for r in self.g]

    def dump(self, indent="\t\t"):
        used = {}
        for y, r in enumerate(self.g):
            for x, c in enumerate(r):
                if c[1] != " ":
                    if c[1] in used:
                        print("DUPLICATE MARKER", c[1], used[c[1]], (x, y), file=sys.stderr)
                    used[c[1]] = (x, y)
        ruler = "".join(str(x % 10) + " " for x in range(self.w))
        print(indent + "#" + ruler[1:] if False else indent + "# " + ruler)
        for y, r in enumerate(self.rows()):
            print('%s"%s",  # %d' % (indent, r, y))
        print("# markers:", " ".join("%s=%s" % (k, v) for k, v in sorted(used.items())), file=sys.stderr)
