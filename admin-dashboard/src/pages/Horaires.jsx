"use client"

import { useState, useEffect } from "react"
import { getHoraires, createHoraire, updateHoraire, deleteHoraire } from "../api/horaires"
import { getBuses } from "../api/bus" // Importer la fonction pour récupérer les bus
import { getStations } from "../api/stations" // Importer la fonction pour récupérer les stations
import { FaClock, FaBus, FaPlus, FaEdit, FaTrash, FaCalendarAlt, FaMapMarkerAlt } from "react-icons/fa"
import { motion, AnimatePresence } from "framer-motion"
import "./horaires.css"
import Notification from '../app/components/Notification'

const Horaire = () => {
  const [horaires, setHoraires] = useState([])
  const [buses, setBuses] = useState([]) // État pour stocker les bus
  const [stations, setStations] = useState([]) // État pour stocker les stations
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [showModal, setShowModal] = useState(false)
  const [editId, setEditId] = useState(null)
  const [deleteConfirmId, setDeleteConfirmId] = useState(null)
  const [filterDay, setFilterDay] = useState("")
  const [filterBus, setFilterBus] = useState("") // Filtre par bus
  const [sortBy, setSortBy] = useState("heure_depart")
  const [sortOrder, setSortOrder] = useState("asc")
  const [searchQuery, setSearchQuery] = useState("")
  const [notification, setNotification] = useState({ message: '', type: '', show: false })

  const [formData, setFormData] = useState({
    heure_depart: "",
    jours: ["lundi"],
    bus_id: "",
    ticket: null,
  })

  const jours = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]

  useEffect(() => {
    fetchData()
  }, [])

  const fetchData = async () => {
    setLoading(true)
    try {
      // Récupérer les horaires, bus et stations en parallèle
      const [horairesData, busesData, stationsData] = await Promise.all([getHoraires(), getBuses(), getStations()])

      setHoraires(horairesData)
      setBuses(busesData)
      setStations(stationsData)
      setError(null)
    } catch (err) {
      setError("Erreur lors de la récupération des données")
      console.error(err)
    } finally {
      setLoading(false)
    }
  }

  const handleInputChange = (e) => {
    const { name, value } = e.target

    if (name === "jour") {
      // Mettre à jour jours comme un tableau avec une seule valeur
      setFormData((prev) => ({ ...prev, jours: [value] }))
    } else if (name === "jours") {
      // Gérer la sélection multiple de jours
      const selectedJours = Array.from(e.target.selectedOptions, (option) => option.value)
      setFormData((prev) => ({ ...prev, jours: selectedJours }))
    } else {
      setFormData((prev) => ({ ...prev, [name]: value }))
    }
  }

  const showNotification = (message, type) => {
    setNotification({ message, type, show: true })
    setTimeout(() => {
      setNotification({ message: '', type: '', show: false })
    }, 3000)
  }

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)

    try {
      if (editId) {
        await updateHoraire(editId, formData)
        showNotification('Horaire mis à jour avec succès', 'success')
      } else {
        await createHoraire(formData)
        showNotification('Horaire créé avec succès', 'success')
      }

      await fetchData()
      resetForm()
    } catch (err) {
      console.error('Erreur lors de la sauvegarde de l\'horaire:', err)
      showNotification(err.message || 'Une erreur est survenue', 'error')
    } finally {
      setLoading(false)
    }
  }

  const handleEdit = (horaire) => {
    setEditId(horaire._id)

    // Extraire le bus_id du bon champ
    const busId = horaire.bus?._id || horaire.bus_id?._id || horaire.bus || horaire.bus_id || ""

    // S'assurer que jours est un tableau
    const joursArray = Array.isArray(horaire.jours) ? horaire.jours : horaire.jour ? [horaire.jour] : ["lundi"]

    setFormData({
      heure_depart: horaire.heure_depart,
      jours: joursArray,
      bus_id: busId,
      ticket: horaire.ticket || null,
    })

    setShowModal(true)
  }

  const handleDelete = async (id) => {
    if (window.confirm('Êtes-vous sûr de vouloir supprimer cet horaire ?')) {
      try {
        await deleteHoraire(id)
        showNotification('Horaire supprimé avec succès', 'success')
        await fetchData()
      } catch (err) {
        console.error('Erreur lors de la suppression de l\'horaire:', err)
        showNotification(err.message || 'Une erreur est survenue lors de la suppression', 'error')
      }
    }
  }

  const resetForm = () => {
    setFormData({
      heure_depart: "",
      jours: ["lundi"],
      bus_id: "",
      ticket: null,
    })
    setEditId(null)
    setShowModal(false)
  }

  const toggleSort = (field) => {
    if (sortBy === field) {
      setSortOrder(sortOrder === "asc" ? "desc" : "asc")
    } else {
      setSortBy(field)
      setSortOrder("asc")
    }
  }

  // Extraire le numéro de bus à partir de différents formats possibles
  const getBusNumber = (horaire) => {
    // Vérifier d'abord le bus_id
    if (horaire.bus_id) {
      if (typeof horaire.bus_id === "object" && horaire.bus_id.numero) {
        return horaire.bus_id.numero
      }
      if (typeof horaire.bus_id === "string") {
        // Chercher le bus dans la liste des bus
        const bus = buses.find((b) => b._id === horaire.bus_id)
        return bus ? bus.numero : horaire.bus_id
      }
    }

    // Vérifier ensuite le champ bus
    if (horaire.bus) {
      if (typeof horaire.bus === "object" && horaire.bus.numero) {
        return horaire.bus.numero
      }
      if (typeof horaire.bus === "string") {
        // Chercher le bus dans la liste des bus
        const bus = buses.find((b) => b._id === horaire.bus)
        return bus ? bus.numero : horaire.bus
      }
    }

    return "N/A"
  }

  // Filtrer et trier les horaires
  const filteredHoraires = horaires
    .filter((horaire) => {
      const busNumber = getBusNumber(horaire)

      return (
        (filterDay === "" ||
          (Array.isArray(horaire.jours) && horaire.jours.includes(filterDay)) ||
          horaire.jour === filterDay) &&
        (filterBus === "" || busNumber.toString() === filterBus) &&
        (searchQuery === "" ||
          horaire.heure_depart.toLowerCase().includes(searchQuery.toLowerCase()) ||
          busNumber.toString().toLowerCase().includes(searchQuery.toLowerCase()))
      )
    })
    .sort((a, b) => {
      let aVal = a[sortBy]
      let bVal = b[sortBy]

      if (sortBy === "bus") {
        aVal = getBusNumber(a)
        bVal = getBusNumber(b)
      }

      if (sortOrder === "asc") {
        return aVal > bVal ? 1 : -1
      } else {
        return aVal < bVal ? 1 : -1
      }
    })

  const getDayColor = (jour) => {
    const colors = {
      lundi: "#4299e1", // Bleu
      mardi: "#48bb78", // Vert
      mercredi: "#ecc94b", // Jaune
      jeudi: "#ed8936", // Orange
      vendredi: "#f56565", // Rouge
      samedi: "#9f7aea", // Violet
      dimanche: "#667eea", // Indigo
    }
    return colors[jour] || "#a0aec0"
  }

  return (
    <>
      <Notification 
        message={notification.message}
        type={notification.type}
        onClose={() => setNotification({ message: '', type: '', show: false })}
      />
      <div className="horaires-container">
        <div className="horaires-header">
          <div className="horaires-title">
            <h1>Gestion des Horaires</h1>
            <p>Consultez, filtrez et gérez les horaires des bus</p>
          </div>
          <motion.button
            className="add-button"
            whileHover={{ scale: 1.05 }}
            whileTap={{ scale: 0.95 }}
            onClick={() => setShowModal(true)}
          >
            <FaPlus /> Ajouter un horaire
          </motion.button>
        </div>

        {error && <div className="error-message">{error}</div>}

        <div className="filter-container">
          <div className="search-container">
            <input
              type="text"
              placeholder="Rechercher..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="search-input"
            />
          </div>

          <div className="filter-select">
            <label>Filtrer par jour:</label>
            <select value={filterDay} onChange={(e) => setFilterDay(e.target.value)}>
              <option value="">Tous les jours</option>
              {jours.map((jour) => (
                <option key={jour} value={jour}>
                  {jour.charAt(0).toUpperCase() + jour.slice(1)}
                </option>
              ))}
            </select>
          </div>

          <div className="filter-select">
            <label>Filtrer par bus:</label>
            <select value={filterBus} onChange={(e) => setFilterBus(e.target.value)}>
              <option value="">Tous les bus</option>
              {/* Créer une liste unique de numéros de bus */}
              {buses.map((bus) => (
                <option key={bus._id} value={bus.numero}>
                  Bus {bus.numero}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div className="horaires-stats">
          <div className="stat-card">
            <div className="stat-icon">
              <FaCalendarAlt />
            </div>
            <div className="stat-content">
              <h3>{horaires.length}</h3>
              <p>Horaires au total</p>
            </div>
          </div>
          <div className="stat-card">
            <div className="stat-icon">
              <FaBus />
            </div>
            <div className="stat-content">
              <h3>{buses.length}</h3>
              <p>Bus disponibles</p>
            </div>
          </div>
          <div className="stat-card">
            <div className="stat-icon">
              <FaMapMarkerAlt />
            </div>
            <div className="stat-content">
              <h3>{stations.length}</h3>
              <p>Stations desservies</p>
            </div>
          </div>
        </div>

        {loading && <div className="loading-spinner"></div>}

        <div className="horaires-table-container">
          <table className="horaires-table">
            <thead>
              <tr>
                <th onClick={() => toggleSort("jours")} className={sortBy === "jours" ? `sorted-${sortOrder}` : ""}>
                  Jour
                </th>
                <th
                  onClick={() => toggleSort("heure_depart")}
                  className={sortBy === "heure_depart" ? `sorted-${sortOrder}` : ""}
                >
                  Heure de départ
                </th>
                <th onClick={() => toggleSort("bus")} className={sortBy === "bus" ? `sorted-${sortOrder}` : ""}>
                  Bus
                </th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              <AnimatePresence>
                {filteredHoraires.length > 0 ? (
                  filteredHoraires.map((horaire) => {
                    // Récupérer les informations du bus associé
                    const busNumber = getBusNumber(horaire)
                    const bus = buses.find((b) => b.numero.toString() === busNumber.toString())

                    // Déterminer les stations de départ et d'arrivée (gardé pour utilisation future)
                    let stationDepart = "N/A"
                    let stationArrivee = "N/A"

                    if (bus) {
                      // Chercher les stations dans la liste des stations
                      const departStation = stations.find((s) => s._id === bus.station_depart)
                      const arriveeStation = stations.find((s) => s._id === bus.station_arrivee)

                      stationDepart = departStation ? departStation.nom : "N/A"
                      stationArrivee = arriveeStation ? arriveeStation.nom : "N/A"
                    }

                    // Déterminer les jours pour l'affichage
                    const joursAffichage = Array.isArray(horaire.jours)
                      ? horaire.jours
                      : horaire.jour
                        ? [horaire.jour]
                        : []

                    return (
                      <motion.tr
                        key={horaire._id}
                        initial={{ opacity: 0 }}
                        animate={{ opacity: 1 }}
                        exit={{ opacity: 0 }}
                        transition={{ duration: 0.3 }}
                      >
                        <td>
                          <div className="jours-container">
                            {joursAffichage.map((jour) => (
                              <div key={jour} className="jour-badge" style={{ backgroundColor: getDayColor(jour) }}>
                                {jour.charAt(0).toUpperCase() + jour.slice(1).substring(0, 2)}
                              </div>
                            ))}
                          </div>
                        </td>
                        <td>
                          <div className="time-cell">
                            <FaClock className="time-icon" />
                            {horaire.heure_depart}
                          </div>
                        </td>
                        <td>
                          <div className="bus-badge">
                            <FaBus className="bus-icon" />
                            Bus {busNumber}
                          </div>
                        </td>
                        <td>
                          <div className="action-buttons">
                            <button className="edit-button" onClick={() => handleEdit(horaire)}>
                              <FaEdit />
                            </button>

                            {deleteConfirmId === horaire._id ? (
                              <div className="delete-confirm">
                                <button className="confirm-yes" onClick={() => handleDelete(horaire._id)}>
                                  Oui
                                </button>
                                <button className="confirm-no" onClick={() => setDeleteConfirmId(null)}>
                                  Non
                                </button>
                              </div>
                            ) : (
                              <button className="delete-button" onClick={() => setDeleteConfirmId(horaire._id)}>
                                <FaTrash />
                              </button>
                            )}
                          </div>
                        </td>
                      </motion.tr>
                    )
                  })
                ) : (
                  <tr>
                    <td colSpan="5" className="no-data">
                      {loading ? "Chargement..." : "Aucun horaire trouvé"}
                    </td>
                  </tr>
                )}
              </AnimatePresence>
            </tbody>
          </table>
        </div>

        {/* Modal pour ajouter/modifier un horaire */}
        {showModal && (
          <div className="modal-overlay">
            <motion.div
              className="modal"
              initial={{ scale: 0.8, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ scale: 0.8, opacity: 0 }}
            >
              <div className="modal-header">
                <h2>{editId ? "Modifier l'horaire" : "Ajouter un horaire"}</h2>
                <button className="close-button" onClick={resetForm}>
                  &times;
                </button>
              </div>
              <form onSubmit={handleSubmit}>
                <div className="form-group">
                  <label>Jours:</label>
                  <select
                    name="jours"
                    value={formData.jours}
                    onChange={handleInputChange}
                    required
                    multiple
                    className="multi-select"
                  >
                    {jours.map((jour) => (
                      <option key={jour} value={jour}>
                        {jour.charAt(0).toUpperCase() + jour.slice(1)}
                      </option>
                    ))}
                  </select>
                  <div className="form-hint">Ctrl+clic pour sélectionner plusieurs jours</div>
                </div>
                <div className="form-row">
                  <div className="form-group">
                    <label>Heure de départ:</label>
                    <input
                      type="time"
                      name="heure_depart"
                      value={formData.heure_depart}
                      onChange={handleInputChange}
                      required
                    />
                  </div>
                </div>
                <div className="form-group">
                  <label>Bus:</label>
                  <select
                    name="bus_id"
                    value={formData.bus_id}
                    onChange={handleInputChange}
                    required
                    className="bus-select"
                  >
                    <option value="">Sélectionner un bus</option>
                    {buses.map((bus) => (
                      <option key={bus._id} value={bus._id}>
                        Bus {bus.numero} -{" "}
                        {bus.station_depart
                          ? stations.find((s) => s._id === bus.station_depart)?.nom || "Départ"
                          : "Départ"}{" "}
                        →{" "}
                        {bus.station_arrivee
                          ? stations.find((s) => s._id === bus.station_arrivee)?.nom || "Arrivée"
                          : "Arrivée"}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-buttons">
                  <button type="button" className="cancel-button" onClick={resetForm}>
                    Annuler
                  </button>
                  <button type="submit" className="submit-button" disabled={loading}>
                    {loading ? "Chargement..." : editId ? "Mettre à jour" : "Ajouter"}
                  </button>
                </div>
              </form>
            </motion.div>
          </div>
        )}
      </div>
    </>
  )
}

export default Horaire
