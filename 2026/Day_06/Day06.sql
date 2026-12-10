declare @Input varchar(max) =
'7-8
6-9,8
1-4,6
5-7,6,2
9-2,4
3-1
8-3'

drop table if exists #Input
drop table if exists AOC_2026_Day06_Map
drop table if exists AOC_2026_Day06_Edges
drop table if exists #Corners
drop table if exists #Distances
drop table if exists #Distances1

create table AOC_2026_Day06_Map
	(Light int
	) as node
create table AOC_2026_Day06_Edges as edge
create unique clustered index IX_AOC_2026_Day06_Map on AOC_2026_Day06_Map(Light)
create unique clustered index IX_AOC_2026_Day06_Edges on AOC_2026_Day06_Edges($from_id, $to_id)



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

insert into AOC_2026_Day06_Map
select distinct Light1
from #Input

insert into AOC_2026_Day06_Edges
select a.$node_id, b.$node_id
from AOC_2026_Day06_Map a
	inner join #Input on Light1 = a.Light
	inner join AOC_2026_Day06_Map b on b.Light = Light2

select i.Light StartLight
	, last_value(i1.Light) within group (graph path) LastLight,
	string_agg(cast(i1.Light as varchar(max)), ',') within group (graph path) Rt,
	len(string_agg(cast(isnull(nullif(i1.Light, i1.Light), '1') as varchar(max)), '') within group (graph path)) Steps
into #Distances
from AOC_2026_Day06_Map i,
	AOC_2026_Day06_Edges for path e,
	AOC_2026_Day06_Map for path i1
where match(shortest_path(i(-(e)->i1)+))
	and i.Light in (select c.Light
						from #Corners c
					)

select LastLight Answer1
from #Distances
group by LastLight, Steps
having count(*) = 4

----part 2 works off of the understanding that the wall that's closest to point 1 is the western wall
;with i as
	(select i.Light StartLight
			, last_value(i1.Light) within group (graph path) LastLight,
			string_agg(cast(i1.Light as varchar(max)), ',') within group (graph path) Rt,
			len(string_agg(cast(isnull(nullif(i1.Light, i1.Light), '1') as varchar(max)), '') within group (graph path)) Steps
		from AOC_2026_Day06_Map i,
			AOC_2026_Day06_Edges for path e,
			AOC_2026_Day06_Map for path i1
		where match(shortest_path(i(-(e)->i1)+))
			and i.Light in (1, 2, 3, 2026)
	)
select *
into #Distances1
from i
where LastLight != StartLight

;with Walls as
	(select StartLight, LastLight, Rt Wall
		from #Distances
		where StartLight in (select Light
								from #Corners
							)
			and LastLight in (select Light
								from #Corners
							)
			and Steps = (select sqrt(count(*))
							from AOC_2026_Day06_Map
						) - 1
	)
	, UniqueWalls as
	(select row_number() over(order by StartLight, LastLight) WallID, *
		from Walls a
		where not exists (select *
							from Walls b
							where b.LastLight = a.StartLight
								and b.StartLight = a.LastLight
								and b.StartLight < a.StartLight
						)
	)
	, DistanceFromWalls as
	(select u.WallID, u.Wall, d.StartLight, s.ordinal OrdinalOfSideClosestTo1, d.Steps, row_number() over(partition by u.WallID, d.StartLight order by d.Steps) DistanceRank
		from UniqueWalls u
			cross apply string_split(Wall, ',', 1) s
			inner join #Distances1 d on d.LastLight = cast([value] as int)
									and d.StartLight in (1, 2, 3)
	)
	, ClosestToWalls as
	(select WallID, Wall, StartLight, OrdinalOfSideClosestTo1, Steps
		from DistanceFromWalls
		where DistanceRank = 1
	)
	, ClosestToWallsRanked as
	(select *, row_number() over(partition by WallID order by Steps) rn
		from ClosestToWalls
	)
	, WesternWall as
	(select Wall, OrdinalOfSideClosestTo1, Steps DistanceToSideClosestTo1
		from ClosestToWallsRanked
		where rn = 1
			and StartLight = 1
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
select concat(p2026Y, ',', p2026X) Answer2
from WesternWall w
	cross join ClosestSideTo2026 s2
	cross join (values(47, 30)) p1(y, x)
	cross apply (select s2.Steps DistanceToSideClosestTo2026
					, s2.ordinal OrdinalOfSideClosestTo2026
				) v
	cross apply (select y + (OrdinalOfSideClosestTo2026 - OrdinalOfSideClosestTo1)*iif(OrdinalOfSideClosestTo2026 > OrdinalOfSideClosestTo1, -1, 1) p2026Y
						, x - DistanceToSideClosestTo1 + DistanceToSideClosestTo2026 p2026X) v1