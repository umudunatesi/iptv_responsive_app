import '../domain/live_tv_models.dart';

class LiveTvMockData {
  static const categories = <TvCategory>[
    TvCategory(id: 'all', name: 'TÜMÜ', count: 15008),
    TvCategory(id: 'fav', name: 'FAVORİLER', count: 0),
    TvCategory(id: 'history', name: 'CHANNELS HISTORY', count: 10),
    TvCategory(id: 'screen', name: 'TR SCREEN SAVER', count: 31),
    TvCategory(id: 'bein', name: 'TR BEIN SPORTS', count: 26),
    TvCategory(id: 'ulusal', name: 'TR ULUSAL', count: 43),
  ];

  static const channels = <TvChannel>[
    TvChannel(
      id: '1',
      categoryId: 'bein',
      name: 'beIN SPORTS 1',
      quality: '[HD]',
    ),
    TvChannel(
      id: '2',
      categoryId: 'bein',
      name: 'beIN SPORTS 1 HD',
      quality: '[VIP]',
    ),
    TvChannel(
      id: '3',
      categoryId: 'bein',
      name: 'beIN SPORTS 1',
      quality: '[SD] [Mobile]',
    ),
    TvChannel(
      id: '4',
      categoryId: 'bein',
      name: 'beIN SPORTS 1',
      quality: '[FHD]',
    ),
    TvChannel(
      id: '5',
      categoryId: 'bein',
      name: 'beIN SPORTS 2',
      quality: '[HD]',
    ),
    TvChannel(
      id: '6',
      categoryId: 'bein',
      name: 'beIN SPORTS 2',
      quality: '[FHD]',
    ),
    TvChannel(
      id: '7',
      categoryId: 'bein',
      name: 'beIN SPORTS 3',
      quality: '[FHD]',
    ),
    TvChannel(
      id: '8',
      categoryId: 'bein',
      name: 'beIN SPORTS 3',
      quality: '[HD]',
    ),
    TvChannel(
      id: '9',
      categoryId: 'bein',
      name: 'beIN SPORTS 4',
      quality: '[FHD]',
    ),
    TvChannel(
      id: '10',
      categoryId: 'bein',
      name: 'beIN SPORTS 4',
      quality: '[HD]',
    ),
    TvChannel(
      id: '11',
      categoryId: 'bein',
      name: 'beIN SPORTS 5',
      quality: '[FHD]',
    ),
    TvChannel(
      id: '12',
      categoryId: 'ulusal',
      name: 'TRT 1',
      quality: '[HD]',
    ),
    TvChannel(
      id: '13',
      categoryId: 'ulusal',
      name: 'ATV',
      quality: '[HD]',
    ),
    TvChannel(
      id: '14',
      categoryId: 'ulusal',
      name: 'KANAL D',
      quality: '[HD]',
    ),
  ];

  static List<TvChannel> channelsByCategory(String categoryId) {
    if (categoryId == 'all') return channels;
    return channels.where((e) => e.categoryId == categoryId).toList();
  }
}