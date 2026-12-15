class CargoHelper
{
    mail_cargoes = null;
    pass_cargoes = null;

    constructor() 
    {
        this.mail_cargoes = EvaluateCargo(GSCargo.CC_MAIL, GSCargo.TE_MAIL);
        this.pass_cargoes = EvaluateCargo(GSCargo.CC_PASSENGERS, GSCargo.TE_PASSENGERS);
    }

    function GetPAXCargoes() 
    {
        return this.pass_cargoes;
    }

    function GetMailCargoes()
    {
        return this.mail_cargoes;
    }

    function EvaluateCargo(cargo_flag, town_flag) 
    {
        local items = [];
        local cargo_list = GSCargoList();

        cargo_list.Valuate(GSCargo.HasCargoClass, cargo_flag);

		cargo_list.KeepValue(1);

		cargo_list.Valuate(GSCargo.GetTownEffect);
		cargo_list.KeepValue(town_flag);

        if(cargo_list.Count() < 1) {
            GSLog.Error("No cargo found for flag " + cargo_flag);
            return -1;
        }
        
        foreach(item, value in cargo_list) {
            items.append(item);
        }

        return items;
    }
}