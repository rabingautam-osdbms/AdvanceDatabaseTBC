// Khaja Express · fix_types.js
// Run it ONCE after mongoimport. (Compass users do not need it.)
// mongoimport keeps dates and true/false as text.
// This file turns them into real types. It is safe to run twice.
use("khaja_express")

const yes = (f) => ({ $eq: [ { $toString: "$" + f }, "true" ] })
const day = (f) => ({ $toDate: "$" + f })

db.customers.updateMany({}, [ { $set: {
  joined_on: day("joined_on"), premium: yes("premium") } } ])
db.restaurants.updateMany({}, [ { $set: {
  is_open: yes("is_open"), pure_veg: yes("pure_veg") } } ])
db.dishes.updateMany({}, [ { $set: { available: yes("available") } } ])
db.riders.updateMany({}, [ { $set: {
  joined_on: day("joined_on"), active: yes("active") } } ])
db.orders.updateMany({}, [ { $set: { ordered_at: day("ordered_at") } } ])
db.reviews.updateMany({}, [ { $set: { created_at: day("created_at") } } ])

print("Types fixed. Documents in each collection:")
for (const c of ["customers", "restaurants", "dishes", "riders", "orders", "reviews"]) {
  print("  " + c + ": " + db.getCollection(c).countDocuments())
}
