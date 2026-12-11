
use food_delivery;

// 1. Baseline queries

//Q1 (Query 3 on Mongo D3). Top 10 drivers having in consideration the number of delivered orders and average driver rating.
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $group: {
      _id: "$driver.full_name",
      delivered_orders:  { $sum: 1 },
      avg_driver_rating: { $avg: "$review.driver_rating" }
  }},
  { $sort: { delivered_orders: -1 } },
  { $limit: 10 }
]).explain("executionStats");


//Q2 (Query 4 on MongoDB D3). Revenue and number of completed orders per restaurant.
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $group: {
      _id: "$restaurant.name",
      completed_orders: { $sum: 1 },
      revenue:          { $sum: "$total_amount" }
  }},
  { $sort: { revenue: -1 } }
]).explain("executionStats");

//Q3 (Query 5 on MongoDB D3). Top 10 best-selling dishes and their food type.
//$unwind creates one document per item of each order, so that the quantities can be added.
// The _id has two fields (dish and food type)
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $unwind: "$items" },
  { $group: {
      _id: { dish: "$items.name", food_type: "$restaurant.food_type" },
      units_sold: { $sum: "$items.quantity" }
  }},
  { $sort: { units_sold: -1 } },
  { $limit: 10 }
]).explain("executionStats");


//Q3 (Query 5 on MongoDB D3, modified). Which menu items are the best-sellers and what is their food type?
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $unwind: "$items" },
  { $group: {
      _id: { menu_item_id: "$items.menu_item_id", dish: "$items.name", food_type:"$restaurant.food_type" },
      units_sold: { $sum: "$items.quantity" }
  }},
  { $sort: { units_sold: -1 } },
  { $limit: 10 }
]).explain("executionStats");

//Q4 (Query 6 on MongoDB D3). Average delivery time per restaurant, slowest first
//$project calculates the delivery time of each order before grouping.
//delivered_at - placed_at gives miliseconds, so /60000 gives minutes.
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $project: {
      restaurant: "$restaurant.name",
      delivery_minutes: { $divide: [ { $subtract: ["$delivered_at", "$placed_at"] }, 60000 ] }
  }},
  { $group: {
      _id: "$restaurant",
      avg_delivery_minutes: { $avg: "$delivery_minutes" }
  }},
  { $sort: { avg_delivery_minutes: -1 } }
]).explain("executionStats");

//Q5 (Query 7 on MongoDB D3). Available dishes that were never ordered.
//The menu is inside restaurants and the sold items are inside orders.
//So, we basically $unwind the menu, $lookup the orders that contain each dish, and keep the dishes 
//where the lookup found nothing.
db.restaurants.aggregate([
  { $unwind: "$menu" },
  { $match: { "menu.is_available": true } },
  { $lookup: {
      from: "orders",
      localField: "menu.menu_item_id",
      foreignField: "items.menu_item_id",
      as: "orders_with_dish"
  }},
  { $match: { orders_with_dish: [] } },
  { $project: { _id: 0, restaurant: "$name", dish: "$menu.name", price: "$menu.price" } }
]).explain("executionStats");

//Q6 (Query 8 on MongoDB D3). Restaurants with the most negative reviews (1 or 2 stars).
// $push keeps the comments of those reviews in a list.
db.orders.aggregate([
  { $match: { "review.restaurant_rating": { $lte: 2 } } },
  { $group: {
      _id: "$restaurant.name",
      negative_reviews: { $sum: 1 },
      comments:         { $push: "$review.comment" }
  }},
  { $sort: { negative_reviews: -1 } }
]).explain("executionStats");

//Q7 (Query 9 on MongoDB D3). Drivers with at least 5 five-star ratings on delivered orders.
db.orders.aggregate([
  { $match: { status: "delivered", "review.driver_rating": 5 } },
  { $group: {
      _id: "$driver.full_name",
      five_star_deliveries: { $sum: 1 }
  }},
  { $match: { five_star_deliveries: { $gte: 5 } } },
  { $sort: { five_star_deliveries: -1 } }
]).explain("executionStats");

//Q8 (Query 10 on MongoDB D3). Revenue lost to cancellations and at what stage.
//A cancelled order without a driver was cancelled before a driver was assigned.
//$cond is like CASE WHEN in SQL
db.orders.aggregate([
  { $match: { status: "cancelled" } },
  { $group: {
      _id: { $cond: [ "$driver", "After driver assigned", "Before driver assigned" ] },
      cancelled_orders: { $sum: 1 },
      lost_revenue:     { $sum: "$total_amount" }
  }}
]).explain("executionStats");

//Q9 (Query 11 on MongoDB D3). For each driver we want how many GPS points were recorded, and the time of the first and last point.
//It uses the driver_locations.
//The GPS points only have the driver's id, so $lookup gets the driver's name from the drivers collection.
db.driver_locations.aggregate([
  { $group: {
      _id: "$driver_account_id",
      gps_points: { $sum: 1 },
      first_time: { $min: "$location_time" },
      last_time:  { $max: "$location_time" }
  }},
  { $lookup: {
      from: "drivers",
      localField: "_id",
      foreignField: "_id",
      as: "driver"
  }},
  { $unwind: "$driver" },
  { $project: { _id: 0, driver: "$driver.full_name", gps_points: 1, first_time: 1, last_time: 1 } },
  { $sort: { gps_points: -1 } }
]).explain("executionStats");

//Q10 (Query 12 on MongoDB D3). Latest position of the drivers that are online and share their location.
//It reads the last_location kept in each driver document, so it does not need to go through the whole GPS history.
db.drivers.aggregate([
  { $match: { availability: { $ne: "offline" }, location_sharing_consent: true } },
  { $project: { _id: 0, full_name: 1, availability: 1,
                coordinates: "$last_location.point.coordinates",
                recorded_at: "$last_location.recorded_at" } },
  { $sort: { recorded_at: -1 } }
]).explain("executionStats");



// 2. Ablation testing


//2.1. Rewriting only.

// Q5 (Query 7 on MongoDB D3)- Available dishes that were never ordered.
//The lookup was the problem, it was looking through all orders for each available dish.
//So now, our solution is to read the orders only one time and save the list of ordered dishes.
//Then, we $match the available dishes that are not in that list.
// We do the query in two steps: first we get the list of ordered dishes, then we get the available dishes that are not in that list.
//So, the execution time will be the sum of both explains.
const ordered_dishes = db.orders.distinct("items.menu_item_id");

//1. We measure the time it took to get the list of ordered dishes.
db.orders.explain("executionStats").distinct("items.menu_item_id");
//2. We then measure the time it takes to get the available items that are not on the list.
db.restaurants.aggregate([
  {$unwind: "$menu"},
  {$match: { "menu.is_available": true, "menu.menu_item_id": { $nin: ordered_dishes } }},
  {$project: { _id: 0, restaurant: "$name", dish: "$menu.name", price: "$menu.price" }}
]).explain("executionStats");

//Q6 (Query 8 on MongoDB D3). Restaurants with the most negative reviews (1 or 2 stars).
// The question only asks for the number of negative reviews, so we can remove the comments.
// We can remove the $push and the query will keep the negative reviews.
db.orders.aggregate([
  {$match:{"review.restaurant_rating": {$lte: 2}}},
  {$group:{
    _id:"$restaurant.name",
    negative_reviews: {$sum: 1}
  }},
  {$sort:{negative_reviews: -1}}
]).explain("executionStats");



//2.2. Index only

//Q3 (Query 5 on MongoDB D3)
db.orders.createIndex({status:1});

db.orders.aggregate([
  {$match: {status: "delivered"}},
  {$unwind: "$items"},
  {$group:{
    _id:{menu_item_id: "$items.menu_item_id", dish: "$items.name", food_type:"$restaurant.food_type" },
    units_sold: {$sum: "$items.quantity"}
  }},
  {$sort:{units_sold: -1}},
  {$limit: 10}
]).explain("executionStats");

db.orders.dropIndex("status_1");

//Q5 (Query 7 on MongoDB D3)

db.orders.createIndex({"items.menu_item_id": 1});

db.restaurants.aggregate([
  { $unwind: "$menu" },
  { $match: { "menu.is_available": true } },
  { $lookup: {
      from: "orders",
      localField: "menu.menu_item_id",
      foreignField: "items.menu_item_id",
      as: "orders_with_dish"
  }},
  { $match: { orders_with_dish: [] } },
  { $project: { _id: 0, restaurant: "$name", dish: "$menu.name", price: "$menu.price" } }
]).explain("executionStats");

db.orders.dropIndex("items.menu_item_id_1")

//Q6 (Query 8 on MongoDB D3)
db.orders.createIndex({"review.restaurant_rating": 1});

db.orders.aggregate([
  { $match: { "review.restaurant_rating": { $lte: 2 } } },
  { $group: {
      _id: "$restaurant.name",
      negative_reviews: { $sum: 1 },
      comments:         { $push: "$review.comment" }
  }},
  { $sort: { negative_reviews: -1 } }
]).explain("executionStats");

db.orders.dropIndex("review.restaurant_rating_1");

//Q8 (Query 10 on MongoDB D3)
db.orders.createIndex({status:1});

db.orders.aggregate([
  { $match: { status: "cancelled" } },
  { $group: {
      _id: { $cond: [ "$driver", "After driver assigned", "Before driver assigned" ] },
      cancelled_orders: { $sum: 1 },
      lost_revenue:     { $sum: "$total_amount" }
  }}
]).explain("executionStats");

db.orders.dropIndex("status_1");

//or we can also try with an hashed index:
db.orders.createIndex({status:"hashed"});

db.orders.aggregate([
  { $match: { status: "cancelled" } },
  { $group: {
      _id: { $cond: [ "$driver", "After driver assigned", "Before driver assigned" ] },
      cancelled_orders: { $sum: 1 },
      lost_revenue:     { $sum: "$total_amount" }
  }}
]).explain("executionStats");

db.orders.dropIndex("status_hashed");

//Q10 (Query 12 on MongoDB D3)
db.drivers.createIndex({location_sharing_consent:1, availability:1});
db.drivers.aggregate([
  { $match: { availability: { $ne: "offline" }, location_sharing_consent: true } },
  { $project: { _id: 0, full_name: 1, availability: 1,
                coordinates: "$last_location.point.coordinates",
                recorded_at: "$last_location.recorded_at" } },
  { $sort: { recorded_at: -1 } }
]).explain("executionStats");

db.drivers.dropIndex("location_sharing_consent_1_availability_1");


//3. Full optimization
//Final versions of the queries with the indexes, and with the 
// rewritten versions of the queries (expect queries Q3, Q8 and Q10).

db.orders.createIndex({"items.menu_item_id": 1});
db.orders.createIndex({"review.restaurant_rating":1});
db.orders.createIndex({status:1});
db.drivers.createIndex({location_sharing_consent: 1, availability: 1});

//Q3 (Query 5 on MongoDB D3)
db.orders.aggregate([
  {$match: {status: "delivered"}},
  {$unwind: "$items"},
  {$group:{
    _id:{menu_item_id: "$items.menu_item_id", dish: "$items.name", food_type:"$restaurant.food_type" },
    units_sold: {$sum: "$items.quantity"}
  }},
  {$sort:{units_sold: -1}},
  {$limit: 10}
]).explain("executionStats");

//Q5 (Query 7 on MongoDB D3)
const ordered_dishes_final = db.orders.distinct("items.menu_item_id");
db.orders.explain("executionStats").distinct("items.menu_item_id");
db.restaurants.aggregate([
  {$unwind: "$menu"},
  {$match: { "menu.is_available": true, "menu.menu_item_id": { $nin: ordered_dishes_final } }},
  {$project: { _id: 0, restaurant: "$name", dish: "$menu.name", price: "$menu.price" }}
]).explain("executionStats");

//Q6 (Query 8 on MongoDB D3)
db.orders.aggregate([
  {$match:{"review.restaurant_rating": {$lte: 2}}},
  {$group:{
    _id:"$restaurant.name",
    negative_reviews: {$sum: 1}
  }},
  {$sort:{negative_reviews: -1}}
]).explain("executionStats");

// Q8 (Query 10 on Mongo D3)
db.orders.aggregate([
  { $match: { status: "cancelled" } },
  { $group: {
      _id: { $cond: [ "$driver", "After driver assigned", "Before driver assigned" ] },
      cancelled_orders: { $sum: 1 },
      lost_revenue:     { $sum: "$total_amount" }
  }}
]).explain("executionStats");

// Q10 (Query 12 on MongoDB D3)
db.drivers.aggregate([
  { $match: { availability: { $ne: "offline" }, location_sharing_consent: true } },
  { $project: { _id: 0, full_name: 1, availability: 1,
                coordinates: "$last_location.point.coordinates",
                recorded_at: "$last_location.recorded_at" } },
  { $sort: { recorded_at: -1 } }
]).explain("executionStats");


db.orders.dropIndex("items.menu_item_id_1");
db.orders.dropIndex("review.restaurant_rating_1");
db.orders.dropIndex("status_1");
db.drivers.dropIndex("location_sharing_consent_1_availability_1");

