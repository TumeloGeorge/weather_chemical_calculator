/*
* Name: server.js
* Description: This file sets up an Express server to serve the Angular application and handle API requests.
* @author: Tumelo George
* Date: 2026-02-19
*/

const express = require('express');
const app = express();
const axios = require('axios');
require('dotenv').config();

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Comprehensive CORS middleware
app.use((req, res, next) => {
    // Set CORS headers for all responses
    res.header('Access-Control-Allow-Origin', req.headers.origin || '*');
    res.header('Access-Control-Allow-Credentials', 'true');
    res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS, PATCH');
    res.header('Access-Control-Allow-Headers', 'Origin, X-Requested-With, Content-Type, Accept, Authorization, ngrok-skip-browser-warning');
    res.header('Access-Control-Max-Age', '86400');
    
    // Handle preflight requests
    if (req.method === 'OPTIONS') {
        return res.sendStatus(200);
    }
    
    next();
});

// This is the test api endpoint
app.get('/api/test', (req, res) => {
    res.json({ message: 'Server is working!' });
});

// this is the post test api endpoint
app.post('api/test', (req, res) =>{
    const data = req.body;
    res.json({ message: 'Data received successfully!', data: data });
});

app.get('/api/weather/location', async (req, res) => {
    const { q: location } = req.query;
    const apiKey = process.env.WEATHER_API_KEY;
    try {
        const response = await axios.get(`https://api.openweathermap.org/data/2.5/weather?q=${location}&appid=${apiKey}&units=metric`);
        const apiData = response.data;
        
        // Map the API response to the format expected by the frontend
        const mappedData = {
            temperature: apiData.main.temp,
            humidity: apiData.main.humidity,
            wind_speed: apiData.wind.speed,
            weather: apiData.weather[0].main,
            description: apiData.weather[0].description,
            location: apiData.name,
            country: apiData.sys.country,
            pressure: apiData.main.pressure,
            feels_like: apiData.main.feels_like,
            temp_min: apiData.main.temp_min,
            temp_max: apiData.main.temp_max,
            visibility: apiData.visibility,
            clouds: apiData.clouds.all
        };
        
        res.json(mappedData);
    } catch (error) {
        console.error('Error fetching weather data:', error);
        res.status(500).json({ error: 'Failed to fetch weather data 455' });
    }
});
const port = process.env.PORT || 3000;
app.listen(port, () => {
    console.log(`Server is running on port ${port}`);
});