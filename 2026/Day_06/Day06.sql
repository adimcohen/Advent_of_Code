declare @Input varchar(max) =
'7-8
6-9,8
1-4,6
5-7,6,2
9-2,4
3-1
8-3'

drop table if exists #Input
drop table if exists AOC_2026_Day05_Map
drop table if exists AOC_2026_Day05_Edges
drop table if exists #Corners
drop table if exists #Distances
drop table if exists #Distances1

create table AOC_2026_Day05_Map
	(Light int
	) as node
create table AOC_2026_Day05_Edges as edge
create unique clustered index IX_AOC_2026_Day05_Map on AOC_2026_Day05_Map(Light)
create unique clustered index IX_AOC_2026_Day05_Edges on AOC_2026_Day05_Edges($from_id, $to_id)



;with i as
	(select Light Light1, c.[value] Light2
		from string_split(replace(@Input, char(10), ''), char(13), 1) l
			cross apply (select charindex('-', l.[value], 1) ind) i
			cross apply (select left(l.[value], ind - 1) Light
							, substring(l.[value], ind + 1, len(l.[value])) connections
						) p
			cross apply string_split(connections, ',') c
	)
select Light1, Light2
into #Input
from i
union
select Light2, Light1
from i

select Light1 Light
into #Corners
from #Input
group by Light1
having count(*) = 2

insert into AOC_2026_Day05_Map
select distinct Light1
from #Input

insert into AOC_2026_Day05_Edges
select a.$node_id, b.$node_id
from AOC_2026_Day05_Map a
	inner join #Input on Light1 = a.Light
	inner join AOC_2026_Day05_Map b on b.Light = Light2

select i.Light StartLight
	, last_value(i1.Light) within group (graph path) LastLight,
	string_agg(cast(i1.Light as varchar(max)), ',') within group (graph path) Rt,
	len(string_agg(cast(isnull(nullif(i1.Light, i1.Light), '1') as varchar(max)), '') within group (graph path)) Steps
into #Distances
from AOC_2026_Day05_Map i,
	AOC_2026_Day05_Edges for path e,
	AOC_2026_Day05_Map for path i1
where match(shortest_path(i(-(e)->i1)+))
	and i.Light in (select c.Light
						from #Corners c
					)

select LastLight Answer1
from #Distances
group by LastLight, Steps
having count(*) = 4

----part 2 works off of the understanding that point 1 is closest to the western wall
;with i as
	(select i.Light StartLight
			, last_value(i1.Light) within group (graph path) LastLight,
			string_agg(cast(i1.Light as varchar(max)), ',') within group (graph path) Rt,
			len(string_agg(cast(isnull(nullif(i1.Light, i1.Light), '1') as varchar(max)), '') within group (graph path)) Steps
		from AOC_2026_Day05_Map i,
			AOC_2026_Day05_Edges for path e,
			AOC_2026_Day05_Map for path i1
		where match(shortest_path(i(-(e)->i1)+))
			and i.Light in (1, 2, 3, 2026)
	)
select *
into #Distances1
from i
where LastLight != StartLight

;with ClosestSide as
	(select top 1 LastLight Side, Steps
		from #Distances1
		where StartLight = 1
			and LastLight in (select Light1
								from #Input
								group by Light1
								having count(*) = 3
							)
		order by Steps
	)
	, Walls as
	(select Rt Wall
		from #Distances
		where StartLight in (select Light
								from #Corners
							)
			and LastLight in (select Light
								from #Corners
							)
			and Steps = (select sqrt(count(*))
							from AOC_2026_Day05_Map
						) - 1
	)
	, WesternWall as
	(select top 1 Side, Steps, Wall
		from ClosestSide
			inner join Walls on concat(',', Wall, ',') like concat('%,', Side, ',%')
	)
	, Sides as
	(select cast([value] as int) Side, ordinal
		from WesternWall
			cross apply string_split(Wall, ',', 1)
	)
	, ClosestSideTo2026 as
	(select top 1 s.Side, s.ordinal, d.Steps
		from #Distances1 d
			inner join Sides s on s.Side = LastLight
		where StartLight = 2026
		order by Steps
	)
select concat(p2026Y, ',', p2026X)
from WesternWall w
	inner join Sides sw on sw.Side = w.Side
	cross join ClosestSideTo2026 s2
	cross join (values(47, 30)) p1(y, x)
	cross apply (select w.Steps DistanceToSideClosestTo1
					, sw.ordinal OrdinalOfSideClosestTo1
					, s2.Steps DistanceToSideClosestTo2026
					, s2.ordinal OrdinalOfSideClosestTo2026
				) v
	cross apply (select y + (OrdinalOfSideClosestTo2026 - OrdinalOfSideClosestTo1)*iif(OrdinalOfSideClosestTo2026 > OrdinalOfSideClosestTo1, -1, 1) p2026Y
						, x - DistanceToSideClosestTo1 + DistanceToSideClosestTo2026 p2026X) v1