
use food_delivery;

// Baseline queries

//Query 3. Top 10 drivers having in consideration the number of delivered orders and average driver rating.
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


//Query 4. Revenue and number of completed orders per restaurant.
db.orders.aggregate([
  { $match: { status: "delivered" } },
  { $group: {
      _id: "$restaurant.name",
      completed_orders: { $sum: 1 },
      revenue:          { $sum: "$total_amount" }
  }},
  { $sort: { revenue: -1 } }
]).explain("executionStats");

//Query 5. Top 10 best-selling dishes and their food type.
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

//Query 5 modified. Which menu items are the best-sellers and what is their food type?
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

//Query 6. Average delivery time per restaurant, slowest first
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

//Query 7. Available dishes that were never ordered.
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

//Query 8. Restaurants with the most negative reviews (1 or 2 stars).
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

//Query 9. Drivers with at least 5 five-star ratings on delivered orders.
db.orders.aggregate([
  { $match: { status: "delivered", "review.driver_rating": 5 } },
  { $group: {
      _id: "$driver.full_name",
      five_star_deliveries: { $sum: 1 }
  }},
  { $match: { five_star_deliveries: { $gte: 5 } } },
  { $sort: { five_star_deliveries: -1 } }
]).explain("executionStats");

//Query 10. Revenue lost to cancellations and at what stage.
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

//Query 11. For each driver we want how many GPS points were recorded, and the time of the first and last point.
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

//Query 12. Latest position of the drivers that are online and share their location.
//It reads the last_location kept in each driver document, so it does not need to go through the whole GPS history.
db.drivers.aggregate([
  { $match: { availability: { $ne: "offline" }, location_sharing_consent: true } },
  { $project: { _id: 0, full_name: 1, availability: 1,
                coordinates: "$last_location.point.coordinates",
                recorded_at: "$last_location.recorded_at" } },
  { $sort: { recorded_at: -1 } }
]).explain("executionStats");
