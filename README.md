# Client App — Multi-Vendor E-Commerce Platform

A production-ready Flutter mobile & web customer shopping application.

## Features
- **Dynamic Catalog**: Dynamic categories, subcategories, brands, and product catalog loaded from REST API.
- **Search & Filter**: Search with sorting (price, newest, rating) and multi-attribute filters.
- **Cart & Wishlist**: MongoDB-backed cart and wishlist with stock validation and dynamic price calculation.
- **Checkout & Multi-Vendor Orders**: Support for COD and Razorpay checkout, multi-seller sub-order creation.
- **Orders & Tracking**: Complete order history, detailed delivery progress stepper, invoice and review actions.
- **Reviews & Ratings**: Verified purchase customer ratings, written reviews with image uploads.
- **Address Management**: Multiple saved addresses with default flags and geographic details.
- **Help & Support**: Support ticket creation, message threads, category/priority tracking.
- **Notifications**: Push notification integration, mark-as-read, unread badges.

## Architecture
- **State Management**: GetX
- **Network**: Dio with JWT Bearer Token, automatic refresh token flow, error interceptor
- **Storage**: GetStorage / FlutterSecureStorage
- **Auth**: Firebase Authentication + Backend MongoDB User sync
