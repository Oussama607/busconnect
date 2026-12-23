import React, { useEffect, useState } from "react";
import { 
  Box, 
  Typography, 
  Paper, 
  List, 
  ListItem, 
  ListItemText, 
  Chip, 
  CircularProgress,
  Card,
  CardContent,
  Grid,
  Divider,
  IconButton,
  Tooltip,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Alert,
  Badge,
  Snackbar,
  Slide
} from "@mui/material";
import { 
  ConfirmationNumber as ConfirmationNumberIcon,
  Person as PersonIcon,
  Schedule as ScheduleIcon,
  CalendarToday as CalendarIcon,
  Refresh as RefreshIcon,
  Visibility as VisibilityIcon,
  LocationOn as LocationIcon,
  DirectionsBus as BusIcon,
  Email as EmailIcon,
  Phone as PhoneIcon,
  Euro as EuroIcon,
  AccessTime as TimeIcon,
  Route as RouteIcon,
  Delete as DeleteIcon,
  CheckCircleOutline as CheckCircleOutlineIcon,
  ErrorOutline as ErrorOutlineIcon
} from '@mui/icons-material';
import { getTickets, deleteTicket } from "../api/tickets";

const Tickets = () => {
  const [tickets, setTickets] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [selectedTicket, setSelectedTicket] = useState(null);
  const [detailDialogOpen, setDetailDialogOpen] = useState(false);
  const [snackbarOpen, setSnackbarOpen] = useState(false);
  const [snackbarMessage, setSnackbarMessage] = useState("");
  const [snackbarSeverity, setSnackbarSeverity] = useState("success");

  const fetchTickets = async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getTickets();
      console.log("Données tickets reçues:", data);
      setTickets(data);
    } catch (error) {
      console.error("Erreur lors du chargement des tickets :", error);
      setError("Erreur lors du chargement des tickets");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTickets();
  }, []);

  const getUtilisateurDisplay = (ticket) => {
    if (ticket.utilisateur && typeof ticket.utilisateur === 'object') {
      return {
        nom: ticket.utilisateur.username || ticket.utilisateur.nom || 'Utilisateur',
        email: ticket.utilisateur.email || 'Email non disponible',
        telephone: ticket.utilisateur.telephone || 'Téléphone non disponible'
      };
    }
    if (ticket.utilisateur && typeof ticket.utilisateur === 'string') {
      return {
        nom: `Utilisateur: ${ticket.utilisateur}`,
        email: 'Email non disponible',
        telephone: 'Téléphone non disponible'
      };
    }
    return {
      nom: 'Utilisateur inconnu',
      email: 'Email non disponible',
      telephone: 'Téléphone non disponible'
    };
  };

  const getHoraireDisplay = (ticket) => {
    if (ticket.horaire && typeof ticket.horaire === 'object') {
      return {
        depart: ticket.horaire.heure_depart || 'Non défini',
        arrivee: ticket.horaire.heure_arrivee || 'Non défini',
        ligne: ticket.horaire.ligne || 'Ligne non définie',
        station_depart: ticket.horaire.station_depart || 'Station non définie',
        station_arrivee: ticket.horaire.station_arrivee || 'Station non définie'
      };
    }
    return {
      depart: 'Non défini',
      arrivee: 'Non défini',
      ligne: 'Ligne non définie',
      station_depart: 'Station non définie',
      station_arrivee: 'Station non définie'
    };
  };

  const handleViewDetails = (ticket) => {
    setSelectedTicket(ticket);
    setDetailDialogOpen(true);
  };

  const handleCloseDetails = () => {
    setDetailDialogOpen(false);
    setSelectedTicket(null);
  };

  const handleDeleteTicket = async (ticketId) => {
    if (window.confirm("Êtes-vous sûr de vouloir supprimer ce ticket ?")) {
      try {
        await deleteTicket(ticketId);
        setTickets(tickets.filter(ticket => ticket._id !== ticketId));
        setSnackbarMessage("Ticket supprimé avec succès !");
        setSnackbarSeverity("success");
        setSnackbarOpen(true);
      } catch (error) {
        console.error("Erreur lors de la suppression du ticket :", error);
        setSnackbarMessage("Erreur lors de la suppression du ticket.");
        setSnackbarSeverity("error");
        setSnackbarOpen(true);
      }
    }
  };

  const handleSnackbarClose = (event, reason) => {
    if (reason === 'clickaway') {
      return;
    }
    setSnackbarOpen(false);
  };

  const formatDate = (dateString) => {
    return new Date(dateString).toLocaleDateString('fr-FR', {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit'
    });
  };

  const getStatusColor = (estValide) => {
    return estValide ? 'success' : 'warning';
  };

  const getStatusText = (estValide) => {
    return estValide ? 'Validé' : 'En attente';
  };

  if (loading) {
    return (
      <Box display="flex" flexDirection="column" alignItems="center" justifyContent="center" minHeight="400px">
        <CircularProgress size={60} />
        <Typography variant="h6" sx={{ mt: 2 }}>Chargement des tickets...</Typography>
      </Box>
    );
  }

  if (error) {
    return (
      <Box>
        <Typography variant="h5" fontWeight={700} mb={3}>
          <ConfirmationNumberIcon sx={{ mr: 1, verticalAlign: 'middle' }} /> 
          Liste des Tickets
        </Typography>
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
        <Box display="flex" justifyContent="center">
          <Button onClick={fetchTickets} variant="contained" startIcon={<RefreshIcon />}>
            Réessayer
          </Button>
        </Box>
      </Box>
    );
  }

  return (
    <Box>
      <Box display="flex" justifyContent="space-between" alignItems="center" mb={3}>
        <Typography variant="h5" fontWeight={700}>
          <ConfirmationNumberIcon sx={{ mr: 1, verticalAlign: 'middle' }} /> 
          Gestion des Tickets
        </Typography>
        <Box>
          <Badge badgeContent={tickets.length} color="primary" sx={{ mr: 2 }}>
            <ConfirmationNumberIcon />
          </Badge>
          <Tooltip title="Actualiser">
            <IconButton onClick={fetchTickets} color="primary">
              <RefreshIcon />
            </IconButton>
          </Tooltip>
        </Box>
      </Box>

      {tickets.length === 0 ? (
        <Card>
          <CardContent sx={{ textAlign: 'center', py: 6 }}>
            <ConfirmationNumberIcon sx={{ fontSize: 64, color: 'text.secondary', mb: 2 }} />
            <Typography variant="h6" color="text.secondary">
              Aucun ticket trouvé
            </Typography>
            <Typography variant="body2" color="text.secondary">
              Les tickets apparaîtront ici une fois créés
            </Typography>
          </CardContent>
        </Card>
      ) : (
        <TableContainer component={Paper} elevation={2}>
          <Table>
            <TableHead>
              <TableRow sx={{ backgroundColor: 'primary.main' }}>
                <TableCell sx={{ color: 'white', fontWeight: 'bold' }}>Utilisateur</TableCell>
                <TableCell sx={{ color: 'white', fontWeight: 'bold' }}>Date d'achat</TableCell>
                <TableCell sx={{ color: 'white', fontWeight: 'bold' }}>Statut</TableCell>
                <TableCell sx={{ color: 'white', fontWeight: 'bold' }}>Prix</TableCell>
                <TableCell sx={{ color: 'white', fontWeight: 'bold' }}>Actions</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {tickets.map((ticket, index) => {
                const utilisateur = getUtilisateurDisplay(ticket);
                const horaire = getHoraireDisplay(ticket);
                
                return (
                  <TableRow 
                    key={ticket._id || index}
                    hover
                    sx={{ '&:nth-of-type(odd)': { backgroundColor: 'action.hover' } }}
                  >
                    <TableCell>
                      <Box display="flex" alignItems="center">
                        <PersonIcon sx={{ mr: 1, color: 'text.secondary' }} />
                        <Typography variant="body2">
                          {utilisateur.nom}
                        </Typography>
                      </Box>
                    </TableCell>
                    
                    <TableCell>
                      <Box display="flex" alignItems="center">
                        <CalendarIcon sx={{ mr: 1, color: 'text.secondary' }} />
                        <Typography variant="body2">
                          {formatDate(ticket.date_achat)}
                        </Typography>
                      </Box>
                    </TableCell>
                    
                    <TableCell>
                      <Chip 
                        label={getStatusText(ticket.est_valide)}
                        color={getStatusColor(ticket.est_valide)}
                        size="small"
                        variant="filled"
                      />
                    </TableCell>
                    
                    <TableCell>
                      <Box display="flex" alignItems="center">
                        <Typography variant="body2" fontWeight="medium" color="success.main">
                          {ticket.prix || 'N/A'} TND
                        </Typography>
                      </Box>
                    </TableCell>
                    
                    <TableCell>
                      <Tooltip title="Voir les détails">
                        <IconButton 
                          size="small" 
                          color="primary"
                          onClick={() => handleViewDetails(ticket)}
                        >
                          <VisibilityIcon />
                        </IconButton>
                      </Tooltip>
                      <Tooltip title="Supprimer le ticket">
                        <IconButton 
                          size="small" 
                          color="error"
                          onClick={() => handleDeleteTicket(ticket._id)}
                        >
                          <DeleteIcon />
                        </IconButton>
                      </Tooltip>
                    </TableCell>
                  </TableRow>
                );
              })}
            </TableBody>
          </Table>
        </TableContainer>
      )}

      {/* Dialog pour les détails du ticket */}
      <Dialog 
        open={detailDialogOpen} 
        onClose={handleCloseDetails}
        maxWidth="md"
        fullWidth
      >
        <DialogTitle>
          <Box display="flex" alignItems="center">
            <ConfirmationNumberIcon sx={{ mr: 1, color: 'primary.main' }} />
            Détails du Ticket {selectedTicket?._id?.slice(-8).toUpperCase() || 'N/A'}
          </Box>
        </DialogTitle>
        
        <DialogContent>
          {selectedTicket && (
            <Grid container spacing={3}>
              {/* Informations du ticket */}
              <Grid item xs={12} md={6}>
                <Card variant="outlined">
                  <CardContent>
                    <Typography variant="h6" gutterBottom color="primary">
                      <ConfirmationNumberIcon sx={{ mr: 1, verticalAlign: 'middle' }} />
                      Informations du Ticket
                    </Typography>
                    <Divider sx={{ mb: 2 }} />
                    
                    <Box mb={2}>
                      <Typography variant="body2" color="text.secondary">ID du Ticket</Typography>
                      <Typography variant="body1" fontWeight="medium">
                        {selectedTicket._id || 'N/A'}
                      </Typography>
                    </Box>
                    
                    <Box mb={2}>
                      <Typography variant="body2" color="text.secondary">Date d'achat</Typography>
                      <Typography variant="body1" fontWeight="medium">
                        {formatDate(selectedTicket.date_achat)}
                      </Typography>
                    </Box>
                    
                    <Box mb={2}>
                      <Typography variant="body2" color="text.secondary">Statut</Typography>
                      <Chip 
                        label={getStatusText(selectedTicket.est_valide)}
                        color={getStatusColor(selectedTicket.est_valide)}
                        size="small"
                      />
                    </Box>
                    
                    <Box mb={2}>
                      <Typography variant="body2" color="text.secondary">Prix</Typography>
                      <Typography variant="h6" color="success.main" fontWeight="bold">
                        {selectedTicket.prix || 'N/A'} TND
                      </Typography>
                    </Box>
                  </CardContent>
                </Card>
              </Grid>

              {/* Informations utilisateur */}
              <Grid item xs={12} md={6}>
                <Card variant="outlined">
                  <CardContent>
                    <Typography variant="h6" gutterBottom color="primary">
                      <PersonIcon sx={{ mr: 1, verticalAlign: 'middle' }} />
                      Informations Utilisateur
                    </Typography>
                    <Divider sx={{ mb: 2 }} />
                    
                    {(() => {
                      const utilisateur = getUtilisateurDisplay(selectedTicket);
                      return (
                        <>
                          <Box mb={2}>
                            <Typography variant="body2" color="text.secondary">Nom</Typography>
                            <Typography variant="body1" fontWeight="medium">
                              {utilisateur.nom}
                            </Typography>
                          </Box>
                          
                          <Box mb={2}>
                            <Typography variant="body2" color="text.secondary">Email</Typography>
                            <Box display="flex" alignItems="center">
                              <EmailIcon sx={{ mr: 1, fontSize: 16, color: 'text.secondary' }} />
                              <Typography variant="body1">
                                {utilisateur.email}
                              </Typography>
                            </Box>
                          </Box>
                          
                          <Box mb={2}>
                            <Typography variant="body2" color="text.secondary">Téléphone</Typography>
                            <Box display="flex" alignItems="center">
                              <PhoneIcon sx={{ mr: 1, fontSize: 16, color: 'text.secondary' }} />
                              <Typography variant="body1">
                                {utilisateur.telephone}
                              </Typography>
                            </Box>
                          </Box>
                        </>
                      );
                    })()}
                  </CardContent>
                </Card>
              </Grid>

              {/* Informations voyage */}
              <Grid item xs={12}>
                <Card variant="outlined">
                  <CardContent>
                    <Typography variant="h6" gutterBottom color="primary">
                      <RouteIcon sx={{ mr: 1, verticalAlign: 'middle' }} />
                      Informations du Voyage
                    </Typography>
                    <Divider sx={{ mb: 2 }} />
                    
                    {(() => {
                      const horaire = getHoraireDisplay(selectedTicket);
                      return (
                        <Grid container spacing={2}>
                          <Grid item xs={12} sm={6}>
                            <Box mb={2}>
                              <Typography variant="body2" color="text.secondary">Heure de départ</Typography>
                              <Box display="flex" alignItems="center">
                                <TimeIcon sx={{ mr: 1, fontSize: 16, color: 'success.main' }} />
                                <Typography variant="body1" fontWeight="medium">
                                  {horaire.depart}
                                </Typography>
                              </Box>
                            </Box>
                          </Grid>
                          
                          <Grid item xs={12} sm={6}>
                            <Box mb={2}>
                              <Typography variant="body2" color="text.secondary">Heure d'arrivée</Typography>
                              <Box display="flex" alignItems="center">
                                <TimeIcon sx={{ mr: 1, fontSize: 16, color: 'error.main' }} />
                                <Typography variant="body1" fontWeight="medium">
                                  {horaire.arrivee}
                                </Typography>
                              </Box>
                            </Box>
                          </Grid>
                          
                          <Grid item xs={12} sm={6}>
                            <Box mb={2}>
                              <Typography variant="body2" color="text.secondary">Station de départ</Typography>
                              <Box display="flex" alignItems="center">
                                <LocationIcon sx={{ mr: 1, fontSize: 16, color: 'primary.main' }} />
                                <Typography variant="body1">
                                  {horaire.station_depart}
                                </Typography>
                              </Box>
                            </Box>
                          </Grid>
                          
                          <Grid item xs={12} sm={6}>
                            <Box mb={2}>
                              <Typography variant="body2" color="text.secondary">Station d'arrivée</Typography>
                              <Box display="flex" alignItems="center">
                                <LocationIcon sx={{ mr: 1, fontSize: 16, color: 'secondary.main' }} />
                                <Typography variant="body1">
                                  {horaire.station_arrivee}
                                </Typography>
                              </Box>
                            </Box>
                          </Grid>
                          
                          <Grid item xs={12}>
                            <Box mb={2}>
                              <Typography variant="body2" color="text.secondary">Ligne</Typography>
                              <Box display="flex" alignItems="center">
                                <BusIcon sx={{ mr: 1, fontSize: 16, color: 'info.main' }} />
                                <Typography variant="body1" fontWeight="medium">
                                  {horaire.ligne}
                                </Typography>
                              </Box>
                            </Box>
                          </Grid>
                        </Grid>
                      );
                    })()}
                  </CardContent>
                </Card>
              </Grid>
            </Grid>
          )}
        </DialogContent>
        
        <DialogActions>
          <Button onClick={handleCloseDetails} color="primary" variant="outlined">
            Fermer
          </Button>
          <Button 
            onClick={() => {
              // Ici vous pouvez ajouter la logique pour imprimer ou télécharger le ticket
              console.log('Imprimer ticket:', selectedTicket);
            }}
            color="primary" 
            variant="contained"
            startIcon={<ConfirmationNumberIcon />}
          >
            Imprimer Ticket
          </Button>
        </DialogActions>
      </Dialog>

      {/* Snackbar pour les messages de succès/erreur */}
      <Snackbar
        open={snackbarOpen}
        autoHideDuration={6000}
        onClose={handleSnackbarClose}
        TransitionComponent={Slide}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
      >
        <Alert 
          onClose={handleSnackbarClose} 
          severity={snackbarSeverity} 
          sx={{ width: '100%' }}
          icon={snackbarSeverity === 'success' ? <CheckCircleOutlineIcon /> : <ErrorOutlineIcon />}
        >
          {snackbarMessage}
        </Alert>
      </Snackbar>
    </Box>
  );
};

export default Tickets;