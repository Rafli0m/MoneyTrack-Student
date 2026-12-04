import api from './api';

const dashboardService = {
  getData: async (params = {}) => {
    const response = await api.get('/dashboard', { params });
    return response.data;
  },
};

export default dashboardService;
