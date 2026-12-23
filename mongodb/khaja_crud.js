// Khaja Express · Class 2 · Part 4 · CRUD on the real collections
// Every command of the CRUD slides, in the same order.
// Run:  mongosh < khaja_crud.js     (shows the answer of every command)
//  or:  copy everything and paste it into the Compass shell.
// It changes the collections and then puts everything back.
// Run the WHOLE file, not only a part of it.
use("khaja_express")

// ---- C · Create ----
// 1 · Sign up as customer 50001
db.customers.insertOne({
  customer_id: 50001,
  name: "Your Name",
  email: "your.name@example.com",
  age: 20,
  city: "Kathmandu",
  area: "Thamel",
  joined_on: ISODate("2026-12-23"),
  premium: false,
  wallet: 0
})
//    how many customers now?   → 50001
db.customers.countDocuments()
// 2 · Two new momo dishes for restaurant 8
db.dishes.insertMany([
  { dish_id: 3215, restaurant_id: 8, name: "Cheese Momo",
    category: "Momo", price: 290, type: "veg", spicy: 0, available: true },
  { dish_id: 3216, restaurant_id: 8, name: "Jhol Momo",
    category: "Momo", price: 280, type: "non-veg", spicy: 2, available: true }
])
//    which restaurant is 8?
db.restaurants.findOne({ restaurant_id: 8 }, { _id: 0, name: 1, area: 1, rating: 1, delivery_fee: 1 })
// 3 · Place order 300001 (1 pm Nepal time)
db.orders.insertOne({
  order_id: 300001,
  customer_id: 50001,
  restaurant_id: 8,
  city: "Kathmandu",
  ordered_at: ISODate("2026-12-23T13:00:00+05:45"),
  items: 2,
  amount: 390,
  delivery_fee: 30,
  payment: "eSewa",
  status: "cooking"
})

// ---- R · Read ----
// 4 · Your customer document
db.customers.findOne({ customer_id: 50001 })
// 5 · Your orders
db.orders.find({ customer_id: 50001 }, { _id: 0, order_id: 1, amount: 1, status: 1 })
// 6 · The menu of restaurant 8, cheapest first
db.dishes.find(
  { restaurant_id: 8 },
  { _id: 0, name: 1, price: 1, type: 1 }
).sort({ price: 1, name: 1 })

// ---- U · Update ----
// 7 · Rider 28 picks up your order
db.orders.updateOne(
  { order_id: 300001 },
  { $set: { status: "on_the_way", rider_id: 28 } }
)
//    who is rider 28?
db.riders.findOne({ rider_id: 28 }, { _id: 0, name: 1, vehicle: 1, rating: 1 })
// 8 · Delivered in 24 minutes, 5 stars
db.orders.updateOne(
  { order_id: 300001 },
  { $set: { status: "delivered", delivery_min: 24, rating: 5 } }
)
//    check it
db.orders.findOne({ order_id: 300001 }, { _id: 0, status: 1, rider_id: 1, delivery_min: 1, rating: 1 })
// 9 · Rs 50 cashback and premium
db.customers.updateOne(
  { customer_id: 50001 },
  { $inc: { wallet: 50 }, $set: { premium: true } }
)
//    check it
db.customers.findOne({ customer_id: 50001 }, { _id: 0, name: 1, wallet: 1, premium: 1 })
// 10 · How many momo dishes at restaurant 8?   → 10
db.dishes.countDocuments({ restaurant_id: 8, category: "Momo" })
//     every momo costs Rs 20 more
db.dishes.updateMany(
  { restaurant_id: 8, category: "Momo" },
  { $inc: { price: 20 } }
)
//     check 3 of them
db.dishes.find({ restaurant_id: 8, category: "Momo" }, { _id: 0, name: 1, price: 1 }).sort({ price: 1 }).limit(3)
// 11 · How many open restaurants in Bhaktapur?   → 31
db.restaurants.countDocuments({ city: "Bhaktapur", is_open: true })
//     give them the Tihar offer
db.restaurants.updateMany(
  { city: "Bhaktapur", is_open: true },
  { $set: { offer: "TIHAR10" } }
)
//     check 3 of them
db.restaurants.find({ offer: "TIHAR10" }, { _id: 0, name: 1, offer: 1 }).sort({ restaurant_id: 1 }).limit(3)

// ---- The update toolbox ----
// $set: move to Lalitpur
db.customers.updateOne({ customer_id: 50001 }, { $set: { area: "Jawalakhel", city: "Lalitpur" } })
// $push: a list of favourites
db.customers.updateOne({ customer_id: 50001 }, { $push: { favourites: "Cheese Momo" } })
// $push again
db.customers.updateOne({ customer_id: 50001 }, { $push: { favourites: "Sel Roti" } })
// $pull: take one out
db.customers.updateOne({ customer_id: 50001 }, { $pull: { favourites: "Sel Roti" } })
// $rename: wallet → balance
db.customers.updateOne({ customer_id: 50001 }, { $rename: { wallet: "balance" } })
// $unset: remove age
db.customers.updateOne({ customer_id: 50001 }, { $unset: { age: "" } })
// look at the result
db.customers.findOne({ customer_id: 50001 }, { _id: 0 })
// rename balance back to wallet
db.customers.updateOne({ customer_id: 50001 }, { $rename: { balance: "wallet" } })

// ---- Three mistakes (they are comments: remove the // to try them) ----
// 1 · number in quotes: matchedCount 0, nothing changes
// db.customers.updateOne({ customer_id: "50001" }, { $set: { premium: false } })
// 2 · no $ word: MongoInvalidArgumentError: Update document requires atomic operators
// db.customers.updateOne({ customer_id: 50001 }, { premium: false })
// 3 · capital C: another, empty collection → 0
// db.Customers.countDocuments()

// ---- Create and delete a review ----
// 12 · Write a 5-star review
db.reviews.insertOne({
  review_id: 61387,
  order_id: 300001,
  customer_id: 50001,
  restaurant_id: 8,
  stars: 5,
  comment: "Cheese momo was amazing!",
  created_at: ISODate("2026-12-23T14:10:00+05:45"),
  helpful: 0
})
//     is it there?   → 1
db.reviews.countDocuments({ review_id: 61387 })
//     delete it again   → { acknowledged: true, deletedCount: 1 }
db.reviews.deleteOne({ review_id: 61387 })

// ---- D · Delete what you made ----
// 13 · Your two dishes?   → 2
db.dishes.countDocuments({ dish_id: { $in: [3215, 3216] } })
//     delete them   → { acknowledged: true, deletedCount: 2 }
db.dishes.deleteMany({ dish_id: { $in: [3215, 3216] } })
// 14 · Delete your order   → { acknowledged: true, deletedCount: 1 }
db.orders.deleteOne({ order_id: 300001 })
// 15 · Delete your customer   → { acknowledged: true, deletedCount: 1 }
db.customers.deleteOne({ customer_id: 50001 })
//     orders back to   → 200000
db.orders.countDocuments()
//     customers back to   → 50000
db.customers.countDocuments()

// ---- Put things back ----
// 16 · Momo prices back down (8, because 2 dishes are already gone)
db.dishes.updateMany({ restaurant_id: 8, category: "Momo" }, { $inc: { price: -20 } })
// 17 · Remove the Tihar offers
db.restaurants.updateMany({ offer: { $exists: true } }, { $unset: { offer: "" } })
//     Buff Momo costs again   → { name: 'Buff Momo', price: 240 }
db.dishes.findOne({ dish_id: 49 }, { _id: 0, name: 1, price: 1 })

// ---- Practice ----
// P1 · Join as rider 1201
db.riders.insertOne({
  rider_id: 1201, name: "Your Name", city: "Pokhara", vehicle: "cycle",
  joined_on: ISODate("2026-12-23"), rating: 5, active: true
})
// P2 · Riders in Pokhara on a cycle   → 8
db.riders.countDocuments({ city: "Pokhara", vehicle: "cycle" })
// P3 · Change your vehicle
db.riders.updateOne({ rider_id: 1201 }, { $set: { vehicle: "e-bike" } })
// P4 · Delete rider 1201   → { acknowledged: true, deletedCount: 1 }
db.riders.deleteOne({ rider_id: 1201 })
// P5 · Closed restaurants in Kathmandu   → 12
db.restaurants.countDocuments({ city: "Kathmandu", is_open: false })
// P6 · A bonus for every Dharan rider
db.riders.updateMany({ city: "Dharan" }, { $set: { bonus: 500 } })
// P7 · 3 riders with the bonus
db.riders.find({ bonus: 500 }, { _id: 0, name: 1, vehicle: 1, bonus: 1 }).sort({ rider_id: 1 }).limit(3)
// P8 · Remove the bonus again
db.riders.updateMany({ bonus: { $exists: true } }, { $unset: { bonus: "" } })
