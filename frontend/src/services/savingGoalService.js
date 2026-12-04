import api from './api';

const savingGoalService = {
  getAll: async () => {
    const response = await api.get('/saving-goals');
    return response.data;
  },

  getById: async (id) => {
    const response = await api.get(`/saving-goals/${id}`);
    return response.data;
  },

  create: async (data) => {
    const response = await api.post('/saving-goals', data);
    return response.data;
  },

  update: async (id, data) => {
    const response = await api.put(`/saving-goals/${id}`, data);
    return response.data;
  },

  delete: async (id) => {
    const response = await api.delete(`/saving-goals/${id}`);
    return response.data;
  },

  addFunds: async (id, nominal) => {
    const response = await api.post(`/saving-goals/${id}/add-funds`, { nominal });
    return response.data;
  },

  withdrawFunds: async (id, nominal) => {
    const response = await api.post(`/saving-goals/${id}/withdraw-funds`, { nominal });
    return response.data;
  },
};

export default savingGoalService;
