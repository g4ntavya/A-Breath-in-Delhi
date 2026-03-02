# A Breath in Delhi

Welcome to a rather sobering, yet beautifully crafted personal exposure simulator. I built this little project in just one day for the Swift Student Challenge, turning a grim reality into an interactive, educational experience.

This app is designed to show you exactly what breathing in Delhi's winter air means for your body. It is not just about numbers on a screen; it is about how those numbers affect you depending on who you are and what you do throughout your day.

## What is this?

A Breath in Delhi takes a typical winter day's AQI curve and lets you see your cumulative PM2.5 dose. It is a pure Swift and SwiftUI experience that calculates your exposure based on:

*   **Who you are:** Choose a profile (Adult, Child, Elderly, or someone with Asthma) to see how different lungs and breathing rates handle the air.
*   **Your routine:** Tweak your daily schedule. Are you commuting? Sleeping? Exercising? 
*   **Your protection:** Swap out your transport mode, throw on an N95 mask, or turn on an air purifier to see how much of a difference it actually makes.

The app dives deep into the metrics, giving you a stark comparison against WHO safe limits, your daily cigarette equivalent, and even the potential impact on your life expectancy. It also breaks down Delhi's Graded Response Action Plan (GRAP) so you know what the city is supposed to do when things get rough.

## The Visuals

Here is a glimpse into the app, taking you from the initial shock value down to the granular breakdown of a day in the smog.

<div style="display: flex; overflow-x: auto; gap: 16px; padding-bottom: 10px;">
  <img src="ss/1.png" width="220" alt="Welcome Screen">
  <img src="ss/2.png" width="220" alt="Profile Selection">
  <img src="ss/3.png" width="220" alt="Main Simulation Dashboard">
  <img src="ss/4.png" width="220" alt="Exposure Details">
  <img src="ss/5.png" width="220" alt="Actionable Insights">
</div>

## The Tech

For the folks who like looking under the hood:
*   **Framework:** Built entirely with SwiftUI.
*   **Design:** Features a dynamic atmospheric background that responds to AQI severity and your breathing intensity, plus a heavy use of custom liquid glass effects.
*   **Engine:** The core calculations live in a pure Swift `ExposureEngine` that handles interpolation, exertion multipliers, and indoor reduction factors without touching the UI.

Take a deep breath (preferably through a HEPA filter) and explore the code!
