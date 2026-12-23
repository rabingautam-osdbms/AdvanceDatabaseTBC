// Khaja Express · Class 2 · Part 5 · every question of the query playground
// Run:  mongosh < khaja_queries.js     (shows the answer of every question)
//  or:  copy a line and paste it into the Compass shell.
// It only reads: nothing in the database changes.
use("khaja_express")

// ---- Level 1 · equal and AND ----
// 1 · How many customers live in Pokhara?   → 7057
db.customers.countDocuments({ city: "Pokhara" })
// 2 · Premium customers in Dharan   → 485
db.customers.countDocuments({ city: "Dharan", premium: true })
// 3 · Riders in Kathmandu on a cycle   → 22
db.riders.countDocuments({ city: "Kathmandu", vehicle: "cycle" })
// 4 · Dishes cheaper than Rs 50   → 115
db.dishes.countDocuments({ price: { $lt: 50 } })

// ---- Level 2 · project, sort, limit ----
// The 5 Pokhara premium customers with the most money
db.customers.find({ city: "Pokhara", premium: true }, { _id: 0, name: 1, wallet: 1 }).sort({ wallet: -1, name: 1 }).limit(5)
//    how many Pokhara premium customers?   → 787
db.customers.countDocuments({ city: "Pokhara", premium: true })
// 5 · The 5 best pure-veg restaurants in Kathmandu
db.restaurants.find({ city: "Kathmandu", pure_veg: true }, { _id: 0, name: 1, rating: 1 }).sort({ rating: -1, name: 1 }).limit(5)
// 6 · Lalitpur restaurants rated 4.7 or more
db.restaurants.find({ city: "Lalitpur", rating: { $gte: 4.7 } }, { _id: 0, name: 1, rating: 1 }).sort({ rating: -1, name: 1 })

// ---- Level 3 · $in, $or, $exists ----
// 7 · Delivered in under 10 minutes   → 4287
db.orders.countDocuments({ delivery_min: { $lt: 10 } })
// 8 · Butwal orders paid with eSewa or Khalti   → 7717
db.orders.countDocuments({ city: "Butwal", payment: { $in: ["eSewa", "Khalti"] } })
// 9 · Cancelled, OR slower than 60 minutes   → 14649
db.orders.countDocuments({ $or: [ { status: "cancelled" }, { delivery_min: { $gt: 60 } } ] })
// 10 · Delivered, but no rating   → 84057
db.orders.countDocuments({ status: "delivered", rating: { $exists: false } })

// ---- Level 4 · text and dates ----
// 11 · Restaurants with momo in the name   → 85
db.restaurants.countDocuments({ name: /momo/i })
// 12 · Bad reviews that say late
db.reviews.find({ comment: /late/i, stars: { $lte: 2 } }, { _id: 0, stars: 1, comment: 1 }).sort({ review_id: 1 }).limit(3)
//     how many?   → 241
db.reviews.countDocuments({ comment: /late/i, stars: { $lte: 2 } })
// 13 · Orders on 1 January 2026, Nepal time   → 273
db.orders.countDocuments({
  ordered_at: { $gte: ISODate("2026-01-01T00:00:00+05:45"),
                $lt:  ISODate("2026-01-02T00:00:00+05:45") }
})
// 14 · Customers who joined in December 2026   → 523
db.customers.countDocuments({ joined_on: { $gte: ISODate("2026-12-01") } })

// ---- Right now and the biggest ----
// 15 · Orders still cooking or on the way
db.orders.find({ status: { $in: ["cooking", "on_the_way"] } }, { _id: 0, order_id: 1, city: 1, status: 1 }).sort({ order_id: 1 })
// 16 · The 5 biggest orders
db.orders.find({}, { _id: 0, order_id: 1, city: 1, amount: 1 }).sort({ amount: -1 }).limit(5)

// ---- Detective ----
// The biggest order, every field
db.orders.find({}, { _id: 0 }).sort({ amount: -1 }).limit(1)
//    customer 33165 is
db.customers.findOne({ customer_id: 33165 }, { _id: 0, name: 1, city: 1, premium: 1 })
//    restaurant 129 is
db.restaurants.findOne({ restaurant_id: 129 }, { _id: 0, name: 1, cuisine: 1, rating: 1 })

// ---- Guess the count ----
// Orders paid in Cash   → 59933
db.orders.countDocuments({ payment: "Cash" })
// Premium customers   → 5912
db.customers.countDocuments({ premium: true })
// 5-star reviews   → 29460
db.reviews.countDocuments({ stars: 5 })
// Orders in Kathmandu   → 59754
db.orders.countDocuments({ city: "Kathmandu" })

// ---- Practice ----
// P1 · Riders who are not active   → 129
db.riders.countDocuments({ active: false })
// P2 · Customers older than 60   → 9
db.customers.countDocuments({ age: { $gt: 60 } })
// P3 · The 3 newest restaurants
db.restaurants.find({}, { _id: 0, name: 1, opened: 1 }).sort({ opened: -1, name: 1 }).limit(3)
// P4 · Non-veg dishes, spicy 3, under Rs 250   → 76
db.dishes.countDocuments({ type: "non-veg", spicy: 3, price: { $lt: 250 } })
// P5 · Orders with the coupon MOMO50   → 4713
db.orders.countDocuments({ coupon: "MOMO50" })
// P6 · Reviews that mention momo   → 5333
db.reviews.countDocuments({ comment: /momo/i })
// P7 · Pokhara orders, cancelled, paid by Card   → 197
db.orders.countDocuments({ city: "Pokhara", status: "cancelled", payment: "Card" })
// P8 · Chitwan premium customers with Rs 1000+   → 169
db.customers.countDocuments({ city: "Chitwan", premium: true, wallet: { $gte: 1000 } })
