# Trip cost in the home currency

## Goal

The trip details page shows the total amount spent in the trip's home
currency. Expenses are converted with exchange rates from the Frankfurter
rates API.

## Scope

In: the trip detail screen, and the code it needs to get rates and add up
the expenses.

Out: the trips list, the Rates tab and its converter, settings and the
expense form stay as they are. No new package.

## Rate date

Convert each expense at the rate published for the expense's own date,
not at today's rate. For some days, like weekends, Frankfurter answers
with a rate from an earlier date than the one asked for. Use the rate it
answers with, and the date it reports for it.

## Rounding

Convert every expense without rounding it, add the converted amounts, and
round only the final figure, once, to the home currency's smallest unit.

## Missing rates

If even one expense cannot be converted, because the API has no rate for
its currency or because a request fails, show no figure for the trip.
Never show a sum of only the expenses that could be converted.

## Returning to the app

If the figure could not be loaded and the user leaves the app and comes
back to it, load the figure again without waiting for a tap. If the figure
is already on screen, coming back to the app does not load it again.
