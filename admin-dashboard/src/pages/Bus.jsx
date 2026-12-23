"use client"

import React, { useEffect, useState } from "react"
import { Dialog } from "@mui/material"
import { getBuses, deleteBus, getBusDetails } from "../api/bus"
import { getStations } from "../api/stations"
import "../styles/BusDashboard.css" // Import du fichier CSS
import { FaBus, FaEdit, FaMapMarkedAlt, FaTrashAlt, FaSearch, FaSync } from "react-icons/fa";
import Notification from '../app/components/Notification';

// Import custom components
import BusStatsCard from "../app/components/BusStatsCard"
import BusFormWrapper from "../app/components//BusFormWrapper"
import BusTrajetManager from "../app/components//BusTrajetManager"

const Bus = () => {
  // State for bus list and loading
  const [buses, setBuses] = useState([])
  const [filteredBuses, setFilteredBuses] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)

  // State for dialogs
  const [openFormDialog, setOpenFormDialog] = useState(false)
  const [openTrajetDialog, setOpenTrajetDialog] = useState(false)
  const [formMode, setFormMode] = useState("create")
  const [selectedBus, setSelectedBus] = useState(null)

  // State for filters
  const [searchQuery, setSearchQuery] = useState("")
  const [statusFilter, setStatusFilter] = useState("Tous les statuts")

  // State for stations
  const [stations, setStations] = useState([])

  // Stats for the dashboard
  const [stats, setStats] = useState({
    total: 0,
    disponible: 0,
    enMaintenance: 0,
    enService: 0,
  })

  const [notification, setNotification] = useState({ message: '', type: '', show: false });

  // Fetch buses and stations on component mount
  useEffect(() => {
    fetchBuses()
    fetchStations()
  }, [])

  // Apply filters when buses, searchQuery, or statusFilter changes
  useEffect(() => {
    applyFilters()
  }, [buses, searchQuery, statusFilter])

  // Calculate stats when buses change
  useEffect(() => {
    calculateStats()
  }, [buses])

  // Function to fetch buses
  const fetchBuses = async () => {
    try {
      setLoading(true)
      setError(null)
      const data = await getBuses()
      console.log("Buses récupérés:", data)
      setBuses(data)
    } catch (err) {
      console.error("Erreur lors de la récupération des bus:", err)
      setError(err.message || "Une erreur est survenue lors du chargement des bus")
    } finally {
      setLoading(false)
    }
  }

  // Fonction pour récupérer les stations
  const fetchStations = async () => {
    try {
      const data = await getStations()
      console.log("Stations récupérées:", data)
      setStations(data)
    } catch (err) {
      console.error("Erreur lors de la récupération des stations:", err)
    }
  }

  // Function to apply filters
  const applyFilters = () => {
    if (!buses || buses.length === 0) {
      setFilteredBuses([])
      return
    }

    let result = [...buses]

    // Apply search filter
    if (searchQuery) {
      const query = searchQuery.toLowerCase()
      result = result.filter(
        (bus) =>
          (bus.numero && bus.numero.toLowerCase().includes(query)) ||
          (bus.matricule && bus.matricule.toLowerCase().includes(query)),
      )
    }

    // Apply status filter
    if (statusFilter !== "Tous les statuts") {
      const status = statusFilter.toLowerCase()
      result = result.filter((bus) => bus.statut && bus.statut.toLowerCase() === status)
    }

    setFilteredBuses(result)
  }

  // Function to calculate stats
  const calculateStats = () => {
    if (!buses || buses.length === 0) {
      setStats({
        total: 0,
        disponible: 0,
        enMaintenance: 0,
        enService: 0,
      })
      return
    }

    const newStats = {
      total: buses.length,
      disponible: buses.filter((bus) => bus.statut === "disponible").length,
      enMaintenance: buses.filter((bus) => bus.statut === "en maintenance").length,
      enService: buses.filter((bus) => bus.statut === "en service").length,
    }

    setStats(newStats)
  }

  // Handle opening the form dialog for creating a new bus
  const handleOpenCreateDialog = () => {
    setFormMode("create")
    setSelectedBus(null)
    setOpenFormDialog(true)
  }

  // Handle opening the form dialog for editing a bus
  const handleOpenEditDialog = async (busId) => {
    try {
      setLoading(true)
      const busDetails = await getBusDetails(busId)
      setSelectedBus(busDetails)
      setFormMode("edit")
      setOpenFormDialog(true)
    } catch (err) {
      console.error("Erreur lors de la récupération des détails du bus:", err)
      setError(err.message || "Une erreur est survenue")
    } finally {
      setLoading(false)
    }
  }

  // Handle opening the trajet manager dialog
  const handleOpenTrajetDialog = async (busId) => {
    try {
      setLoading(true)
      const busDetails = await getBusDetails(busId)
      setSelectedBus(busDetails)
      setOpenTrajetDialog(true)
    } catch (err) {
      console.error("Erreur lors de la récupération des détails du bus:", err)
      setError(err.message || "Une erreur est survenue")
    } finally {
      setLoading(false)
    }
  }

  // Handle closing dialogs
  const handleCloseDialog = () => {
    setOpenFormDialog(false)
    setOpenTrajetDialog(false)
    setSelectedBus(null)
  }

  const showNotification = (message, type) => {
    setNotification({ message, type, show: true });
    setTimeout(() => {
      setNotification({ message: '', type: '', show: false });
    }, 3000);
  };

  const handleFormSubmit = async (formData) => {
    try {
      await fetchBuses();
      showNotification(formData._id ? 'Bus mis à jour avec succès' : 'Bus créé avec succès', 'success');
      handleCloseDialog();
    } catch (error) {
      console.error('Erreur lors de la soumission du formulaire:', error);
      showNotification(error.message || 'Une erreur est survenue', 'error');
    }
  };

  const handleDelete = async (busId) => {
    if (window.confirm('Êtes-vous sûr de vouloir supprimer ce bus ?')) {
      try {
        await deleteBus(busId);
        showNotification('Bus supprimé avec succès', 'success');
        await fetchBuses();
      } catch (err) {
        console.error('Erreur lors de la suppression du bus:', err);
        showNotification(err.message || 'Une erreur est survenue lors de la suppression', 'error');
      }
    }
  };

  // Fonction simplifiée pour obtenir le nom d'une station
  const getStationName = (stationId) => {
    if (!stationId) return "Station inconnue"

    // Si c'est un objet avec un nom
    if (typeof stationId === "object" && stationId !== null) {
      if (stationId.nom) return stationId.nom
      if (stationId.name) return stationId.name
    }

    // Si c'est un ID, chercher dans le tableau des stations
    if (stations && stations.length > 0) {
      const station = stations.find((s) => s._id === stationId || s.id === stationId)
      if (station) return station.nom
    }

    // Si c'est une chaîne qui pourrait être le nom
    if (typeof stationId === "string") {
      return stationId
    }

    return "Station inconnue"
  }

  const formatTrajetAvecStationsLocales = (bus) => {
    if (!bus || !bus.trajet || !Array.isArray(bus.trajet)) return bus;
    
    // Copier le bus
    const formattedBus = { ...bus };
    
    // Formater le trajet avec toutes les informations disponibles
    formattedBus.trajet = bus.trajet.map(station => {
      // Si la station est un objet avec un nom, utiliser le nom
      if (station && typeof station === 'object' && station.nom) {
        return station.nom;
      }
      
      // Si la station est un ID, chercher dans le tableau des stations
      if ((typeof station === 'string' && station !== "Station inconnue") || 
          (station && typeof station === 'object' && (station._id || station.id))) {
        const stationId = typeof station === 'string' ? station : (station._id || station.id);
        
        // Chercher dans le tableau des stations
        const foundStation = stations.find(s => s._id === stationId || s.id === stationId);
        if (foundStation && foundStation.nom) {
          return foundStation.nom;
        }
        
        // Station trouvée mais sans nom, essayer d'utiliser le code
        if (foundStation && foundStation.code) {
          return `Station ${foundStation.code}`;
        }
        
        // Station non trouvée, utiliser l'ID
        return `Station ${stationId.substring(0, 6)}...`;
      }
      
      return "Station inconnue";
    });
    
    return formattedBus;
  };
  const renderTrajet = (bus) => {
    if (!bus.trajet || bus.trajet.length === 0) {
      return <span className="no-trajet">Aucun trajet défini</span>;
    }
  
    return (
      <div className="trajet-display">
        {bus.trajet.map((station, index) => {
          let stationName = "Station inconnue";
  
          // Si c'est un objet avec un nom
          if (typeof station === "object" && station !== null) {
            if (station.nom) stationName = station.nom;
            else if (station.name) stationName = station.name;
          }
          // Si c'est une chaîne
          else if (typeof station === "string") {
            // Si ce n'est pas "Station inconnue", utiliser la chaîne
            if (station !== "Station inconnue") {
              stationName = station;
            } 
            // Sinon, essayer de trouver la station par son ID
            else if (stations && stations.length > 0) {
              const foundStation = stations.find(s => s._id === station || s.id === station);
              if (foundStation) {
                stationName = foundStation.nom || `Station ${foundStation.code || foundStation._id}`;
              }
            }
          }
  
          return (
            <React.Fragment key={index}>
              <span className="station-name">{stationName}</span>
              {index < bus.trajet.length - 1 && <span className="trajet-separator">→</span>}
            </React.Fragment>
          );
        })}
      </div>
    );
  };
  return (
    <div className="dashboard-container">
      <div className="dashboard-header">
        <div className="dashboard-title">
          <h1>Gestion des Bus</h1>
          <p>Gérez votre flotte de bus et leurs trajets</p>
        </div>
        <button className="add-button" onClick={handleOpenCreateDialog}>
          <span>+</span> Ajouter un bus
        </button>
      </div>

      {/* Stats Cards */}
      <div className="stats-container">
        <BusStatsCard stats={stats} />
      </div>

      {/* Filtres */}
      <div className="filters-container">
        <div className="filters-left">
          <div className="search-box">
          <span className="search-icon">
  <FaSearch />
</span>            <input
              type="text"
              placeholder="Rechercher un bus..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
            />
          </div>
          <div className="filter-group">
            <label htmlFor="status-filter">Statut</label>
            <div className="dropdown">
              <select id="status-filter" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
                <option value="Tous les statuts">Tous les statuts</option>
                <option value="disponible">Disponible</option>
                <option value="en maintenance">En maintenance</option>
                <option value="en service">En service</option>
                <option value="hors service">Hors service</option>
              </select>
            </div>
          </div>
          <button className="refresh-button" onClick={fetchBuses} disabled={loading}>
            <span className="refresh-icon">↻</span> Actualiser
          </button>
        </div>
        <div className="filters-right">
          <button className="refresh-button" onClick={fetchBuses} disabled={loading}>
            <span className="refresh-icon">↻</span> Actualiser
          </button>
        </div>
      </div>

      {/* Error Message */}
      {error && <div className="error-message">{error}</div>}

      {/* Bus Table */}
      <div className="table-container">
        {loading ? (
          <div className="loading-spinner"></div>
        ) : (
          <table className="data-table">
            <thead>
              <tr>
                <th>Numéro</th>
                <th>Capacité</th>
                <th>Type</th>
                <th>Statut</th>
                <th>Trajet</th>
                <th>Station départ</th>
                <th>Station arrivée</th>
                <th>Matricule</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {!filteredBuses || filteredBuses.length === 0 ? (
                <tr>
                  <td colSpan={9} className="no-data-message">
                    Aucun bus trouvé
                  </td>
                </tr>
              ) : (
                filteredBuses.map((bus) => (
                  <tr key={bus._id || bus.id}>
                    <td>
                      <div className="bus-info">
                      <div className="bus-icon">
  <FaBus />
</div>                        <span>{bus.numero}</span>
                      </div>
                    </td>
                    <td>
                      <div className="capacity-badge">
                        {bus.capacite} <span>places</span>
                      </div>
                    </td>
                    <td>
                      <span className="bus-type">{bus.type?.toUpperCase() || "N/A"}</span>
                    </td>
                    <td>
                      <span className={`status-badge ${bus.statut}`}>
                        {bus.statut === "disponible" && <span className="checkmark">✓</span>}
                        {bus.statut?.charAt(0).toUpperCase() + bus.statut?.slice(1) || "N/A"}
                      </span>
                    </td>
                    <td className="trajet-cell">{renderTrajet(bus)}</td>
                    <td>{getStationName(bus.station_depart)}</td>
                    <td>{getStationName(bus.station_arrivee)}</td>
                    <td>
                      <span className="matricule-badge">{bus.matricule}</span>
                    </td>
                    <td className="actions-cell">
                    <button className="action-button edit" onClick={() => handleOpenEditDialog(bus._id || bus.id)}>
  <FaEdit />
</button>
<button className="action-button view" onClick={() => handleOpenTrajetDialog(bus._id || bus.id)}>
  <FaMapMarkedAlt />
</button>
<button className="action-button delete" onClick={() => handleDelete(bus._id || bus.id)}>
  <FaTrashAlt />
</button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        )}
      </div>

      <Dialog 
  open={openFormDialog} 
  onClose={handleCloseDialog} 
  maxWidth="md" 
  fullWidth 
  PaperProps={{
    style: {
      width: '100%',
      maxWidth: '650px',
      margin: '0 auto'
    }
  }}
>
  <div className="modal-container" style={{ width: '100%' }}>
    <BusFormWrapper
      mode={formMode}
      bus={selectedBus}
      stations={stations}
      onSubmit={handleFormSubmit}
      onCancel={handleCloseDialog}
    />
  </div>
</Dialog>
      <Dialog 
  open={openTrajetDialog} 
  onClose={handleCloseDialog} 
  maxWidth="lg" 
  fullWidth 
  PaperProps={{
    style: {
      width: '100%',
      maxWidth: '800px',
      margin: '0 auto'
    }
  }}
>
  {selectedBus && (
    <div className="modal-container large" style={{ width: '100%' }}>
      <BusTrajetManager
        busId={selectedBus._id || selectedBus.id}
        initialData={selectedBus}
        stations={stations}
        onClose={handleCloseDialog}
      />
    </div>
  )}
</Dialog>
      <Notification 
        message={notification.message}
        type={notification.type}
        onClose={() => setNotification({ message: '', type: '', show: false })}
      />
    </div>
  )
}

export default Bus
