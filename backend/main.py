from fastapi import FastAPI, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import create_engine, Column, Integer, Float, String, DateTime
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session
from datetime import datetime

# --- CONFIGURACIÓN BASE DE DATOS (PostgreSQL) ---
# Formato: postgresql://usuario:password@localhost/nombre_db
DATABASE_URL = "postgresql://christian:password123@localhost/neuro_db"

engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# --- MODELO SQL (La Tabla) ---
class Record(Base):
    __tablename__ = "reaction_records"
    id = Column(Integer, primary_key=True, index=True)
    user_device = Column(String, index=True)
    reaction_time_ms = Column(Integer)
    created_at = Column(DateTime, default=datetime.utcnow)

# Crear tablas si no existen
Base.metadata.create_all(bind=engine)

# --- MODELO DE DATOS (Validación) ---
class RecordCreate(BaseModel):
    user_device: str
    reaction_time_ms: int

# --- API ---
app = FastAPI()

# Dependencia para conectar a la DB
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

@app.get("/")
def read_root():
    return {"status": "online", "db": "PostgreSQL"}

@app.post("/api/record/")
def create_record(record: RecordCreate, db: Session = Depends(get_db)):
    db_record = Record(user_device=record.user_device, reaction_time_ms=record.reaction_time_ms)
    db.add(db_record)
    db.commit()
    db.refresh(db_record)
    return {"status": "success", "id": db_record.id}

@app.get("/api/records/")
def read_records(db: Session = Depends(get_db)):
    return db.query(Record).all()