"""A small cache simulator. It replays a memory trace and counts hits and misses."""


class Cache:
    def __init__(self, size, block, ways, policy):
        self.block = block                          # bytes in one block
        self.ways = ways                            # blocks each set can hold
        self.policy = policy                        # "LRU" or "FIFO"
        self.num_sets = size // (block * ways)
        self.sets = [[] for _ in range(self.num_sets)]
        self.hits = 0
        self.misses = 0

    def access(self, address):
        block_number = address // self.block
        index = block_number % self.num_sets        # which set it belongs to
        tag = block_number // self.num_sets         # which block it is
        lines = self.sets[index]                    # first item = next to be removed

        if tag in lines:
            self.hits += 1
            if self.policy == "LRU":                # just used, so move it to the back
                lines.remove(tag)
                lines.append(tag)
        else:
            self.misses += 1
            if len(lines) == self.ways:             # set is full, so remove one
                lines.pop(0)
            lines.append(tag)

    def miss_rate(self):
        return self.misses / (self.hits + self.misses)


def read_trace(path):
    """Read lines like 'R 00000100' and return the addresses."""
    with open(path) as f:
        return [int(line.split()[1], 16) for line in f if line.strip()]


def simulate(addresses, size, block=16, ways=1, policy="LRU"):
    cache = Cache(size, block, ways, policy)
    for address in addresses:
        cache.access(address)
    return cache


def self_test():
    """Small cases worked out by hand: 64-byte cache, 16-byte blocks."""
    cases = [
        ([0, 64, 0, 64],    1, "LRU",  0, 4),
        ([0, 64, 0, 64],    2, "LRU",  2, 2),
        ([0, 32, 0, 64, 0], 2, "LRU",  2, 3),
        ([0, 32, 0, 64, 0], 2, "FIFO", 1, 4),
    ]
    for addresses, ways, policy, hits, misses in cases:
        c = simulate(addresses, 64, 16, ways, policy)
        assert (c.hits, c.misses) == (hits, misses), (addresses, ways, policy)
    print("ALL CACHE TESTS PASSED")


if __name__ == "__main__":
    self_test()
    print("\n1 KB direct-mapped cache, 16-byte blocks")
    for name in ["row", "col", "copy", "sort"]:
        c = simulate(read_trace(f"traces/{name}.txt"), 1024)
        print(f"{name:5} hits={c.hits:5} misses={c.misses:5} miss rate={c.miss_rate():.1%}")