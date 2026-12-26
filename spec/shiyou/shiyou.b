@moduledoc """
shiyou (仕様): what kyoujin keeps and what it owes. This is the one place to change first; `spec/check.b` holds it against the code.

    size(promises) #=> 4
"""

use("retsu", [:size])

@doc """
promises: What kyoujin keeps. Each `name` is the name of a test, and `says` is the promise in plain words.

    promises[0][:name] #=> "a key is let through so many times, and again when the first of them is old enough"
"""
def promises()
  [
    {
      name: "a key is let through so many times, and again when the first of them is old enough",
      says: "a limit is a number of tries within a time"
    },
    {
      name: "one key's haste holds back no other, and an old key is not kept",
      says: "each key is counted alone, and the count does not grow for ever"
    },
    {
      name: "a limiter that would never let anyone through is refused",
      says: "a limit that is a mistake is refused when it is made"
    },
    {
      name: "a kept limiter counts what every process tells it",
      says: "a service that answers in many processes counts in one place"
    }
  ]
end

@doc """
owed: What kyoujin wants and has not built, in building order: a `name` for the test that will hold it, what it `says`, and the names it comes `after`.

    size(owed) #=> 0
"""
def owed()
  []
end
