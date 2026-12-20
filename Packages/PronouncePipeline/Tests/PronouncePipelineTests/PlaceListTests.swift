import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the list of US places that `gaps` reads (D-315, D-323, D-325, D-326).
internal struct PlaceListTests {
    @Test
    internal func `D-323 a Census place loses its type word and a Massachusetts town its Town`() {
        let cases: [((legal: String, state: String), name: String?)] = [
            (("Fort Worth city", "Texas"), "Fort Worth"),
            (("Raynham town", "Massachusetts"), "Raynham"),
            (("Weymouth Town city", "Massachusetts"), "Weymouth"),
            (("Old Town city", "Maine"), "Old Town"),
            (("Carson City", "Nevada"), "Carson City"),
            (("Elk Grove township", "Illinois"), "Elk Grove"),
            (("Ranson corporation", "West Virginia"), "Ranson"),
            (("Union Town town", "Ohio"), "Union Town"),
            (("County Line town", "Alabama"), "County Line"),
            (("La Cañada Flintridge city", "California"), "La Cañada Flintridge"),
        ]
        for (place, name) in cases {
            #expect(PlaceList.cleanedName(place.legal, state: place.state) == name, "\(place)")
        }
    }

    @Test
    internal func `D-323 remainders, consolidated governments, and odd names are skipped`() {
        for legal in [
            "Indianapolis city (balance)", "Macon-Bibb County", "Lexington-Fayette urban county",
            "Athens-Clarke County unified government", "Islamorada, Village of Islands village",
            "Sperry/Goodrich township", "Township 1",
        ] {
            #expect(PlaceList.cleanedName(legal, state: "Ohio") == nil, "\(legal)")
        }
    }

    @Test
    internal func `D-325 a charter township and a bracketed common name`() {
        #expect(PlaceList.cleanedName("Zeeland charter township", state: "Michigan") == "Zeeland")
        #expect(
            PlaceList.cleanedName("San Buenaventura (Ventura) city", state: "California")
                == "Ventura")
        #expect(
            PlaceList.cleanedName("El Paso de Robles (Paso Robles) city", state: "California")
                == "Paso Robles")
    }

    @Test
    internal func `D-326 an Alaska city and borough loses the whole phrase`() {
        #expect(PlaceList.cleanedName("Juneau city and borough", state: "Alaska") == "Juneau")
    }

    @Test
    internal func `D-315 active places and towns, once each, largest population first`() throws {
        let rows = [
            "SUMLEV,STATE,COUNTY,PLACE,COUSUB,CONCIT,PRIMGEO_FLAG,FUNCSTAT,NAME,STNAME,"
                + "ESTIMATESBASE2020,POPESTIMATE2025",
            "162,48,000,27000,00000,00000,0,A,Fort Worth city,Texas,918000,1000000",
            "061,25,005,00000,55955,00000,0,A,Raynham town,Massachusetts,15000,15500",
            "162,25,000,00000,00000,00000,0,A,Raynham town,Massachusetts,15000,14000",
            "162,48,000,00001,00000,00000,0,I,Gone city,Texas,10,20000",
            "050,48,439,00000,00000,00000,0,A,Tarrant County,Texas,2000000,2200000",
            #"162,12,000,00002,00000,00000,0,A,"#
                + #""Islamorada, Village of Islands village",Florida,7000,7100"#,
            "162,06,000,00003,00000,00000,0,A,La Cañada Flintridge city,California,20000,20000",
        ]
        let data = try #require((rows.joined(separator: "\r\n") + "\r\n").data(using: .isoLatin1))
        let list = try PlaceList.read(data, file: "sub-est2025.csv")
        #expect(
            list.places == [
                PlaceList.Place(name: "Fort Worth", state: "Texas", population: 1_000_000),
                PlaceList.Place(
                    name: "La Cañada Flintridge", state: "California", population: 20_000),
                PlaceList.Place(name: "Raynham", state: "Massachusetts", population: 15_500),
            ])
    }
}
