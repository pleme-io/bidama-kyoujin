@moduledoc """
kyoujin (強靭, resilience) — how many times a caller may ask in a while, and what is said when it asks too often.

A `limiter` is data: how many, within how long, and when each key asked.
`admit` answers with the limiter that comes after, so whoever holds it, a
process or a test, holds all of it. It keeps no key longer than it matters.
`kept` puts one in a process of its own, for a service that answers each
request in another.

    l = limiter(1, 1000)
    a = admit(l, "k", 0)
    [a[:admitted], admit(a[:limiter], "k", 999)[:admitted], admit(a[:limiter], "k", 1000)[:admitted]] #=> [true, false, true]
"""

use("jisho", [:merge])
use("retsu", %i[is_empty size])
use("tesuto/tansaku", [:prove])

@doc """
limiter: at most `count` within `within` milliseconds, for each key.

    limiter(2, 1000) #=> {count: 2, within: 1000, asked: {}}
"""
def limiter(count, within)
  if count < 1 or within < 1
    raise(:bad_option, "a limiter counts at least one, within some time")
  end
  {count:, within:, asked: {}}
end

def lately(l, now)
  rows = map(
    (e) -> [e[0], filter((t) -> now - t < l[:within], e[1])],
    map_entries(l[:asked])
  )
  reduce(
    (acc, e) -> assoc(acc, e[0], e[1]),
    {},
    filter((e) -> not is_empty(e[1]), rows)
  )
end

@doc """
quota: how many more times a key may ask now, and when it may ask again.

    quota(limiter(2, 1000), "k", 0) #=> {left: 2, again: 0}
"""
def quota(l, key, now)
  times = get(lately(l, now), key) or []
  left = blue::max(0, l[:count] - size(times))
  {
    left:,
    again: if left > 0
      now
    else
      times[size(times) - l[:count]] + l[:within]
    end
  }
end

@doc """
admit: whether a key may ask now, how many times are left after, when it may ask again, and the limiter that comes after. Asking when it may not is not counted, so patience is always rewarded.
"""
def admit(l, key, now)
  before = quota(l, key, now)
  kept_times = lately(l, now)
  admitted = before[:left] > 0
  after = if admitted
    assoc(kept_times, key, append(get(kept_times, key) or [], [now]))
  else
    kept_times
  end
  next_one = assoc(l, :asked, after)
  merge(quota(next_one, key, now), {admitted:, limiter: next_one})
end

@doc """
kept: a limiter in a process of its own. `asks` and `strikes` speak to it.
"""
def kept(l)
  spawn_server(
    fn(said, held)
      now = said[2]
      key = said[1]
      if said[0] == :strike
        admit(held, key, now)[:limiter]
      else
        send(said[3], [:quota, quota(held, key, now)])
        held
      end
    end,
    l
  )
end

@doc """
strike: one more time counted for a key, with no answer waited for.
"""
def strike(pid, key, now)
  send(pid, [:strike, key, now])
  nil
end

@doc """
allowed?: whether a key may still ask. When the holder does not answer within two seconds, nobody may: a limit that cannot be read is not a limit lifted.
"""
def allowed?(pid, key, now)
  send(pid, [:quota, key, now, self])
  receive(%i[quota _], 2000, [:quota, {left: 0}])[1][:left] > 0
end

test "a key is let through so many times, and again when the first of them is old enough"
  one = admit(limiter(2, 100), "k", 0)
  two = admit(one[:limiter], "k", 50)
  three = admit(two[:limiter], "k", 99)
  assert [one[:left], two[:left], three[:left]] == [1, 0, 0]
  assert [one[:admitted], two[:admitted], three[:admitted]] ==
    [true, true, false]
  assert three[:again] == 100
  assert admit(three[:limiter], "k", 100)[:admitted]
  assert not get(
    admit(admit(three[:limiter], "k", 100)[:limiter], "k", 149),
    :admitted
  )
end

test "one key's haste holds back no other, and an old key is not kept"
  one = admit(limiter(1, 100), "a", 0)
  assert admit(one[:limiter], "b", 1)[:admitted]
  later = admit(one[:limiter], "b", 100)
  assert jisho::keys(later[:limiter][:asked]) == ["b"]
end

test "a limiter that would never let anyone through is refused"
  assert (limiter(0, 1) rescue :refused) == :refused
  assert (limiter(1, 0) rescue :refused) == :refused
end

test "a kept limiter counts what every process tells it"
  pid = kept(limiter(2, 100))
  assert allowed?(pid, "k", 0)
  strike(pid, "k", 0)
  strike(pid, "k", 1)
  assert not allowed?(pid, "k", 2)
  assert allowed?(pid, "k", 100)
end

def asked_or_waited(message, s)
  if message == :wait
    if s[:now] < 8
      {**s, now: s[:now] + 1}
    end
  else
    answer = admit(s[:limiter], "k", s[:now])
    let_in = if answer[:admitted]
      append(s[:let_in], [s[:now]])
    else
      s[:let_in]
    end
    {**s, limiter: answer[:limiter], let_in:}
  end
end

test "over every order of asking and waiting, no window ever lets in more than its count"
  within = (t, s) -> size(filter((u) -> u >= t and u < t + 3, s[:let_in]))
  o = prove(
    {
      start: [{limiter: limiter(2, 3), now: 0, let_in: []}],
      moves: (_s) -> %i[ask wait],
      step: asked_or_waited,
      always: [
        [
          "two in any three",
          (s) -> is_empty(filter((t) -> within(t, s) > 2, s[:let_in]))
        ]
      ],
      sometimes: [["the limit is met", (s) -> size(s[:let_in]) > 2]]
    },
    {}
  )
  assert o[:states] > 100
end
