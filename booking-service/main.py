"""
Booking Service - Ticket Booking Management Service
"""
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import List, Optional
import os

app = FastAPI(title="Booking Service", version="1.0.0")


class HealthResponse(BaseModel):
    status: str
    service: str


class Ticket(BaseModel):
    id: Optional[int] = None
    user_id: int
    route: str
    seat: str
    status: str = "booked"


@app.get("/health", response_model=HealthResponse)
async def health():
    """Health check endpoint"""
    return {"status": "healthy", "service": "booking-service"}


@app.get("/")
async def root():
    """Root endpoint"""
    return {"service": "booking-service", "version": "1.0.0"}


@app.post("/bookings")
async def create_booking(ticket: Ticket):
    """Create a new booking (placeholder)"""
    return {"message": "Booking created", "ticket_id": 123}


@app.get("/bookings/{booking_id}")
async def get_booking(booking_id: int):
    """Get booking by ID (placeholder)"""
    return {"booking_id": booking_id, "status": "booked", "route": "Moscow-St.Petersburg"}


@app.get("/bookings")
async def list_bookings(user_id: Optional[int] = None):
    """List all bookings (placeholder)"""
    return {"bookings": []}


@app.delete("/bookings/{booking_id}")
async def cancel_booking(booking_id: int):
    """Cancel a booking (placeholder)"""
    return {"message": f"Booking {booking_id} cancelled"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001)

