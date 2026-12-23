// Class 1 · every command from the slides, in order.
// In Compass click "Open MongoDB shell", then paste one command at a time.
// Or run the whole file in a terminal:  mongosh < students_crud.js

// ---- Start
use("college")      // in a file, write use with brackets and quotes

// ---- C = Create
db.students.insertOne({
  name: "Asha Rai",
  age: 21,
  city: "Pokhara",
  skills: ["SQL", "Python"]
})

db.students.insertMany([
  { name: "Bikash Thapa", age: 23, city: "Kathmandu", skills: ["Java"] },
  { name: "Chandni Gurung", age: 20, city: "Pokhara", skills: ["SQL"] },
  { name: "Deepak Karki", age: 25, city: "Butwal", email: "deepak@example.com" },
  { name: "Elina Shrestha", age: 22, city: "Kathmandu", skills: ["Python", "Excel"] }
])

db.students.countDocuments()

// ---- R = Read
db.students.find()

db.students.find({ city: "Pokhara" })

db.students.findOne({ name: "Asha Rai" })

db.students.find({ age: 22 }, { _id: 0, name: 1 })

db.students.find({ age: { $gt: 22 } }, { _id: 0, name: 1, age: 1 })

db.students.find({ city: "Kathmandu", age: { $lt: 23 } }, { _id: 0, name: 1 })

db.students.find({ city: { $in: ["Pokhara", "Butwal"] } }, { _id: 0, name: 1 })

db.students.find({ skills: "SQL" }, { _id: 0, name: 1 })

db.students.find({ skills: { $exists: false } }, { _id: 0, name: 1 })

db.students.find({}, { _id: 0, name: 1, age: 1 }).sort({ age: -1 }).limit(3)

// ---- U = Update
db.students.updateOne(
  { name: "Asha Rai" },
  { $set: { age: 22 } }
)

db.students.updateOne(
  { name: "Asha Rai" },
  { $push: { skills: "MongoDB" } }
)

db.students.updateMany(
  { city: "Kathmandu" },
  { $set: { hostel: true } }
)

// ---- D = Delete (Deepak)
db.students.countDocuments({ name: "Deepak Karki" })

db.students.deleteOne({ name: "Deepak Karki" })

db.students.countDocuments()

// ---- Practice answers
db.students.insertOne({ name: "Farhan Ansari", age: 24, city: "Birgunj", skills: ["Excel"] })

db.students.find({ skills: "Excel" }, { _id: 0, name: 1, city: 1 })

db.students.find({ age: { $gte: 22 } }, { _id: 0, name: 1, age: 1 }).sort({ age: 1 })

db.students.updateOne({ name: "Chandni Gurung" }, { $set: { city: "Dharan" } })

db.students.deleteOne({ name: "Farhan Ansari" })

db.students.countDocuments()
