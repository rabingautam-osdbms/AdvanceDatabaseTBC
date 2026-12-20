// Class 2 · Khaja Express: every MongoDB command from the slides, in class order.
// In Compass click "Open MongoDB shell" (or use mongosh), then paste one block at a time.
// First import data/orders.csv and data/restaurants.json (Part 2 of Class 2).

// ---- Part 2 · check the import
use khaja_express
show collections
db.orders.countDocuments()
db.restaurants.countDocuments()

// ---- Part 2 · first look at one order
db.orders.findOne({ order_id: 100001 })

// ---- Part 2 · clean the CSV types (safe to run twice)
db.orders.updateMany({}, [ { $set: {
  ordered_at: { $toDate: "$ordered_at" },
  is_veg:     { $eq: [ { $toString: "$is_veg" }, "true" ] },
  items:      { $cond: [ { $isArray: "$items" },
                         "$items",
                         { $split: ["$items", "|"] } ] }
} } ])

// ---- Part 2 · the same order after cleaning
db.orders.findOne(
  { order_id: 100001 },
  { _id: 0, ordered_at: 1, items: 1, is_veg: 1 }
)

// ---- Part 1 · 5 biggest orders in Pokhara (compare with SQL)
db.orders.find(
  { city: "Pokhara" },                              // WHERE
  { _id: 0, order_id: 1, restaurant: 1, amount: 1 } // SELECT these fields
).sort({ amount: -1, order_id: 1 }).limit(5)

// ---- Part 3 · anatomy of find(): 3 latest Momo orders in Dharan
db.orders.find(
  { city: "Dharan", cuisine: "Momo" },
  { _id: 0, order_id: 1, ordered_at: 1, items: 1, amount: 1 }
).sort({ ordered_at: -1 }).limit(3)

// ---- Part 3 · guess the count: Rs 500 to 1,000
db.orders.countDocuments({ amount: { $gte: 500, $lte: 1000 } })

// ---- Part 3 · guess the count: Lalitpur, Momo or Newari, eSewa
db.orders.countDocuments({
  city: "Lalitpur",
  cuisine: { $in: ["Momo", "Newari"] },
  payment: "eSewa"
})

// ---- Part 3 · guess the count: angry customers
db.orders.countDocuments({
  $or: [ { rating: 1 }, { delivery_min: { $gt: 60 } } ]
})

// ---- Part 3 · New Year's Eve vs a normal December day
db.orders.countDocuments({
  ordered_at: { $gte: ISODate("2025-12-31T00:00:00+05:45"),
                $lt:  ISODate("2026-01-01T00:00:00+05:45") }
})
db.orders.countDocuments({
  ordered_at: { $gte: ISODate("2025-12-10T00:00:00+05:45"),
                $lt:  ISODate("2025-12-11T00:00:00+05:45") }
})

// ---- Part 3 · coupons and missing ratings
db.orders.countDocuments({ coupon: { $exists: true } })
db.orders.countDocuments({ rating: { $exists: false } })

// ---- Part 3 · distinct values
db.orders.distinct("payment")
db.orders.distinct("city")

// ---- Part 3 · regex and dot notation
db.restaurants.find(
  { name: /momo/i },
  { _id: 0, name: 1, "address.city": 1 }
)

// ---- Part 3 · nested fields, array values, flexible schema
db.restaurants.countDocuments({ "address.city": "Pokhara" })
db.restaurants.find({ tags: "Veg friendly" }, { _id: 0, name: 1, tags: 1 })
db.restaurants.find({ jain_food: { $exists: true } }, { _id: 0, name: 1, pure_veg: 1, jain_food: 1 })

// ---- Part 3 · arrays in orders
db.orders.countDocuments({ items: "Yomari" })
db.orders.countDocuments({ items: { $all: ["Buff Momo", "Coke"] } })
db.orders.countDocuments({ items: { $size: 4 } })

// ---- Part 3 · insertOne
db.orders.insertOne({
  order_id: 200001,
  ordered_at: ISODate("2026-12-20T12:30:00+05:45"),
  customer: "Your Name",
  city: "Kathmandu",
  restaurant: "Momo Mandir",
  items: ["Buff Momo", "Coke"],
  amount: 260,
  status: "on_the_way",
  note: "extra achar please"      // no other order has this field
})

// ---- Part 3 · updateOne with $set, $push, $inc
db.orders.updateOne(
  { order_id: 200001 },
  { $set:  { status: "delivered", delivery_min: 22 },
    $push: { items: "French Fries" },
    $inc:  { amount: 180 } }
)
db.orders.findOne({ order_id: 200001 }, { _id: 0, status: 1, items: 1, amount: 1, delivery_min: 1 })

// ---- Part 3 · updateMany
db.orders.updateMany(
  { status: "cancelled" },
  { $set: { refund: "done" } }
)

// ---- Part 3 · insertMany, deleteMany, deleteOne
db.orders.insertMany([
  { order_id: 900001, customer: "Test User", amount: 1 },
  { order_id: 900002, customer: "Test User", amount: 2 }
])
db.orders.deleteMany({ customer: "Test User" })
db.orders.deleteOne({ order_id: 200001 })
db.orders.countDocuments()

// ---- Part 4 · revenue per city
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $group: { _id: "$city",
              orders:  { $sum: 1 },
              revenue: { $sum: "$amount" } } },
  { $sort: { revenue: -1 } }
])

// ---- Part 4 · busiest hours (Nepal time)
db.orders.aggregate([
  { $group: {
      _id: { $hour: { date: "$ordered_at", timezone: "Asia/Kathmandu" } },
      orders: { $sum: 1 } } },
  { $sort: { orders: -1 } },
  { $limit: 5 }
])

// ---- Part 4 · the time-zone trap (UTC hours)
db.orders.aggregate([
  { $group: { _id: { $hour: "$ordered_at" }, orders: { $sum: 1 } } },
  { $sort: { orders: -1 } },
  { $limit: 1 }
])

// ---- Part 4 · most-ordered items
db.orders.aggregate([
  { $unwind: "$items" },
  { $group: { _id: "$items", times_ordered: { $sum: 1 } } },
  { $sort: { times_ordered: -1 } },
  { $limit: 5 }
])

// ---- Part 4 · $lookup: top restaurants
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $group: { _id: "$restaurant_id", revenue: { $sum: "$amount" } } },
  { $sort: { revenue: -1 } },
  { $limit: 5 },
  { $lookup: { from: "restaurants", localField: "_id",
               foreignField: "_id", as: "r" } },
  { $unwind: "$r" },
  { $project: { _id: 0, restaurant: "$r.name",
                city: "$r.address.city", revenue: 1 } }
])

// ---- Part 4 · ratings by delivery time ($bucket)
db.orders.aggregate([
  { $match: { rating: { $exists: true } } },
  { $bucket: {
      groupBy: "$delivery_min",
      boundaries: [0, 20, 30, 40, 50, 60, 200],
      output: { orders: { $sum: 1 }, avg_rating: { $avg: "$rating" } } } },
  { $project: { orders: 1, avg_rating: { $round: ["$avg_rating", 2] } } }
])

// ---- Part 4 · before an index
let q = { customer: "Kiran Limbu" }
let before = db.orders.find(q).explain("executionStats").executionStats
({ returned: before.nReturned, keysExamined: before.totalKeysExamined,
   docsExamined: before.totalDocsExamined, ms: before.executionTimeMillis })

// ---- Part 4 · after an index
db.orders.createIndex({ customer: 1 })
let after = db.orders.find(q).explain("executionStats").executionStats
({ returned: after.nReturned, keysExamined: after.totalKeysExamined,
   docsExamined: after.totalDocsExamined, ms: after.executionTimeMillis })

// ---- Part 4 · list indexes
db.orders.getIndexes()

// ---- Practice 1
db.orders.countDocuments({ status: "cancelled" })

// ---- Practice 2
db.orders.find(
  { city: "Bhaktapur", rating: 1 },
  { _id: 0, order_id: 1, restaurant: 1, delivery_min: 1, ordered_at: 1 }
).sort({ ordered_at: -1 }).limit(3)

// ---- Practice 3
db.restaurants.find(
  { opened: { $lt: 2015 } },
  { _id: 0, name: 1, opened: 1, "address.city": 1 }
).sort({ opened: 1, name: 1 }).limit(3)

// ---- Practice 4
db.orders.aggregate([
  { $group: { _id: "$rider", deliveries: { $sum: 1 } } },
  { $sort: { deliveries: -1 } },
  { $limit: 3 }
])

// ---- Practice 5
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $group: { _id: "$city", avg_min: { $avg: "$delivery_min" } } },
  { $project: { avg_min: { $round: ["$avg_min", 1] } } },
  { $sort: { avg_min: 1 } }
])

// ---- Practice 6
db.orders.aggregate([
  { $match: { coupon: { $exists: true } } },
  { $group: { _id: "$coupon", used: { $sum: 1 } } },
  { $sort: { used: -1 } }
])

// ---- Practice 7
db.orders.aggregate([
  { $group: {
      _id: { $dateToString: { format: "%Y-%m-%d", date: "$ordered_at",
                              timezone: "Asia/Kathmandu" } },
      orders: { $sum: 1 } } },
  { $sort: { orders: -1 } },
  { $limit: 3 }
])

// ---- Practice 8
db.orders.aggregate([
  { $match: { rating: { $exists: true } } },
  { $group: { _id: "$cuisine", ratings: { $sum: 1 }, avg_rating: { $avg: "$rating" } } },
  { $project: { ratings: 1, avg_rating: { $round: ["$avg_rating", 2] } } },
  { $sort: { avg_rating: -1 } },
  { $limit: 3 }
])
