"use client"

import { FaBus } from "react-icons/fa"

const BusStatsCard = ({ stats }) => {
  return (
    <div className="stats-container">
      <div className="stat-card">
        <div className="stat-icon total">
          <FaBus />
        </div>
        <div className="stat-number">{stats.total}</div>
        <div className="stat-label">Bus Totaux</div>
      </div>
      <div className="stat-card">
        <div className="stat-icon active">
          <span className="checkmark">✓</span>
        </div>
        <div className="stat-number">{stats.disponible}</div>
        <div className="stat-label">Bus Disponibles</div>
      </div>
      <div className="stat-card">
        <div className="stat-icon maintenance">
          <span className="info-icon">i</span>
        </div>
        <div className="stat-number">{stats.enMaintenance}</div>
        <div className="stat-label">En Maintenance</div>
      </div>
      <div className="stat-card">
        <div className="stat-icon in-service">
          <span className="service-icon">S</span>
        </div>
        <div className="stat-number">{stats.enService}</div>
        <div className="stat-label">En Service</div>
      </div>
    </div>
  )
}

export default BusStatsCard
