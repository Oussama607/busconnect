"use client"

import React, { useState } from "react"
import { FaBus, FaEdit, FaTrash, FaRoute, FaArrowRight, FaInfoCircle } from "react-icons/fa"
import { Tooltip, IconButton } from "@mui/material"

const BusTable = ({ buses, loading, onEdit, onDelete, onManageRoute }) => {
  const [expandedTrajet, setExpandedTrajet] = useState(null)

  // Fonction pour afficher/masquer les détails d'un trajet
  const toggleTrajetDetails = (busId) => {
    if (expandedTrajet === busId) {
      setExpandedTrajet(null)
    } else {
      setExpandedTrajet(busId)
    }
  }

  // Rendu des statuts avec badge
  const renderStatusBadge = (status) => {
    let badgeClass = ""

    switch (status) {
      case "disponible":
        badgeClass = "status-badge active"
        break
      case "en service":
        badgeClass = "status-badge in-service"
        break
      case "en maintenance":
        badgeClass = "status-badge maintenance"
        break
      case "hors service":
        badgeClass = "status-badge inactive"
        break
      default:
        badgeClass = "status-badge"
    }

    return (
      <span className={badgeClass}>
        {status === "disponible" && <span className="checkmark">✓</span>}
        {status.charAt(0).toUpperCase() + status.slice(1)}
      </span>
    )
  }

  // Fonction pour afficher un trajet compact (résumé)
  const renderCompactTrajet = (bus) => {
    if (!bus.trajet || bus.trajet.length === 0) {
      return <span className="no-trajet">Aucun trajet défini</span>
    }

    // Afficher le début, la fin et le nombre de stations intermédiaires
    const stationCount = bus.trajet.length
    
    if (stationCount <= 3) {
      return (
        <div className="trajet-display">
          {bus.trajet.map((station, index) => (
            <React.Fragment key={index}>
              <span className="station-name">{station}</span>
              {index < bus.trajet.length - 1 && (
                <span className="trajet-separator">
                  <FaArrowRight />
                </span>
              )}
            </React.Fragment>
          ))}
        </div>
      )
    }

    return (
      <div className="trajet-display">
        <span className="station-name">{bus.trajet[0]}</span>
        <span className="trajet-separator">
          <FaArrowRight />
        </span>
        <span onClick={() => toggleTrajetDetails(bus._id || bus.id)} className="stations-summary">
          {stationCount - 2} station{stationCount - 2 > 1 ? 's' : ''} intermédiaire{stationCount - 2 > 1 ? 's' : ''}
        </span>
        <span className="trajet-separator">
          <FaArrowRight />
        </span>
        <span className="station-name">{bus.trajet[stationCount - 1]}</span>
        <button 
          className="view-trajet-btn"
          onClick={() => toggleTrajetDetails(bus._id || bus.id)}
          title="Voir tout le trajet"
        >
          <FaInfoCircle />
        </button>
      </div>
    )
  }

  // Fonction pour afficher un trajet détaillé
  const renderDetailedTrajet = (bus) => {
    return (
      <div className="trajet-details">
        <div className="trajet-details-header">
          <h4>Trajet complet</h4>
          <button 
            className="close-trajet-btn"
            onClick={() => setExpandedTrajet(null)}
            title="Fermer"
          >
            ×
          </button>
        </div>
        <ol className="trajet-stations-list">
          {bus.trajet.map((station, index) => (
            <li key={index} className={`trajet-detail-station ${index === 0 ? 'depart' : index === bus.trajet.length - 1 ? 'arrivee' : ''}`}>
              {station}
              {index === 0 && <span className="station-tag depart">Départ</span>}
              {index === bus.trajet.length - 1 && <span className="station-tag arrivee">Arrivée</span>}
            </li>
          ))}
        </ol>
        <div className="trajet-details-footer">
          <span className="station-count">
            {bus.trajet.length} station{bus.trajet.length > 1 ? 's' : ''} au total
          </span>
          <button
            className="manage-trajet-btn"
            onClick={() => onManageRoute(bus._id || bus.id)}
          >
            <FaRoute /> Gérer ce trajet
          </button>
        </div>
      </div>
    )
  }

  return (
    <div className="table-container">
      <table className="data-table">
        <thead>
          <tr>
            <th>Numéro</th>
            <th>Matricule</th>
            <th>Type</th>
            <th>Capacité</th>
            <th>Trajet</th>
            <th>Statut</th>
            <th>Actions</th>
          </tr>
        </thead>
        <tbody>
          {loading ? (
            <tr>
              <td colSpan={7} className="loading-message">
                <div className="loading-spinner"></div>
                Chargement des données...
              </td>
            </tr>
          ) : buses.length === 0 ? (
            <tr>
              <td colSpan={7} className="no-data-message">
                <FaBus className="icon" />
                Aucun bus trouvé
              </td>
            </tr>
          ) : (
            buses.map((bus) => (
              <React.Fragment key={bus._id || bus.id}>
                <tr>
                  <td>
                    <div className="bus-info">
                      <FaBus className="bus-icon" />
                      <span>{bus.numero}</span>
                    </div>
                  </td>
                  <td>
                    <div className="matricule-cell">
                      <span className="matricule-badge">{bus.matricule}</span>
                    </div>
                  </td>
                  <td>
                    <span className={`bus-type ${bus.type}`}>{bus.type.charAt(0).toUpperCase() + bus.type.slice(1)}</span>
                  </td>
                  <td className="capacity-cell">
                    <div className="capacity-badge">
                      {bus.capacite} <span>places</span>
                    </div>
                  </td>
                  <td className="trajet-cell">
                    {renderCompactTrajet(bus)}
                  </td>
                  <td>{renderStatusBadge(bus.statut)}</td>
                  <td className="actions-cell">
                    <Tooltip title="Modifier" arrow>
                      <IconButton className="action-button edit" onClick={() => onEdit(bus._id || bus.id)}>
                        <FaEdit />
                      </IconButton>
                    </Tooltip>
                    <Tooltip title="Gérer le trajet" arrow>
                      <IconButton className="action-button view" onClick={() => onManageRoute(bus._id || bus.id)}>
                        <FaRoute />
                      </IconButton>
                    </Tooltip>
                    <Tooltip title="Supprimer" arrow>
                      <IconButton className="action-button delete" onClick={() => onDelete(bus._id || bus.id)}>
                        <FaTrash />
                      </IconButton>
                    </Tooltip>
                  </td>
                </tr>
                {expandedTrajet === (bus._id || bus.id) && (
                  <tr className="trajet-details-row">
                    <td colSpan={7}>
                      {renderDetailedTrajet(bus)}
                    </td>
                  </tr>
                )}
              </React.Fragment>
            ))
          )}
        </tbody>
      </table>
    </div>
  )
}

export default BusTable