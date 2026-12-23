"use client"

import { FaSearch, FaSync } from "react-icons/fa"

const BusFilters = ({ searchQuery, onSearchChange, statusFilter, onStatusFilterChange, onRefresh }) => {
  return (
    <div className="filters-container">
      <div className="search-box">
        <FaSearch className="search-icon" />
        <input
          type="text"
          placeholder="Rechercher un bus..."
          value={searchQuery}
          onChange={(e) => onSearchChange(e.target.value)}
        />
      </div>

      <div className="filter-group">
        <label>Statut</label>
        <div className="dropdown">
          <select value={statusFilter} onChange={(e) => onStatusFilterChange(e.target.value)}>
            <option>Tous les statuts</option>
            <option>Disponible</option>
            <option>En service</option>
            <option>En maintenance</option>
            <option>Hors service</option>
          </select>
        </div>
      </div>

      <button className="refresh-button" onClick={onRefresh}>
        <FaSync /> Actualiser
      </button>
    </div>
  )
}

export default BusFilters
