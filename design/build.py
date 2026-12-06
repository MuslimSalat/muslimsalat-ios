from main import main, canvas, BOARDS
import screens1, screens2, screens3
main(); canvas(len(BOARDS))
screens1.first_run(); screens1.today_board(); screens1.ramadan_board(); screens1.adhan_board()
screens2.qibla_board(); screens2.settings_board(); screens2.location_board(); screens2.states_board(); screens2.updates_board(); screens2.support_board()
screens3.surfaces_board(); screens3.ipad_board()
